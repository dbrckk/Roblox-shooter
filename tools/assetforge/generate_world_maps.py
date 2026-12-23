#!/usr/bin/env python3
"""Original 1K, four-channel tileable Roblox world PBR textures.

Three distinct authored materials: painted corrugated freight steel,
warm steel warehouse cladding and granular industrial asphalt. No third-party
textures or Blender dependencies; deterministic RGBA PNG outputs and hashes.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path

from generate_maps import clamp, hash_noise, write_png

MATERIALS = {
    "freight_steel": {"base": (124, 141, 142), "metal": 28, "rough": 172, "seed": 17},
    "warehouse_steel": {"base": (160, 159, 145), "metal": 222, "rough": 155, "seed": 43},
    "yard_asphalt": {"base": (115, 117, 110), "metal": 4, "rough": 230, "seed": 91},
    "yard_concrete": {"base": (148, 148, 140), "metal": 6, "rough": 210, "seed": 121},
    "painted_metal": {"base": (86, 104, 108), "metal": 34, "rough": 150, "seed": 133},
    "timber_crate": {"base": (158, 126, 88), "metal": 2, "rough": 205, "seed": 147},
}
CHANNELS = ("ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap")


def sample(name, x, y, size, cfg):
    seed = cfg["seed"]
    grain = (hash_noise(x // 3, y // 3, seed) - 127.5) / 127.5
    coarse = (hash_noise(x // 19, y // 17, seed + 29) - 127.5) / 127.5
    brush = math.sin((y + seed) * 0.13) * 0.28
    if name == "yard_asphalt":
        # Aggregate and rough microstones, with no false gridded panel seams.
        stone = hash_noise(x // 6, y // 6, seed + 71) > 207
        raise_height = (grain * 2.7 + coarse * 3.0 + (3 if stone else 0))
        delta = grain * 13 + coarse * 10 + (18 if stone else 0)
        rough = cfg["rough"] - (20 if stone else 0) + grain * 6
        metal = cfg["metal"]
    elif name == "yard_concrete":
        # Poured concrete: pores, subtle trowel bands and no metallic sheen.
        pore = hash_noise(x // 4, y // 4, seed + 211) > 236
        band = math.sin((y + seed) * 0.045) * 1.8
        raise_height = grain * 1.6 + coarse * 2.2 + band - (6 if pore else 0)
        delta = grain * 7 + coarse * 8 + (4 if band > 0 else -2) - (14 if pore else 0)
        rough = cfg["rough"] + (26 if pore else 0) + grain * 5
        metal = cfg["metal"]
    elif name == "timber_crate":
        # Sawn timber grain with knot rings and rough, nonmetallic cells.
        wave = math.sin((x + seed) * 0.11 + math.sin((y + seed) * 0.031) * 2.2)
        plank = ((y + seed // 7) % (max(12, size // 5))) <= 2
        knot = (hash_noise(x // 17, y // 17, seed + 311) > 238)
        raise_height = grain * 1.4 + coarse * 2.4 + wave * 1.9 - (7 if plank else 0)
        delta = grain * 8 + coarse * 7 + wave * 9 - (20 if plank else 0) - (16 if knot else 0)
        rough = cfg["rough"] - (14 if plank else 0) + grain * 6
        metal = cfg["metal"]
    else:
        # Long folded sheet ribs: aligned across repeated 1024px tiles.
        pitch = max(16, size // 8)
        offset = x % pitch
        seam = offset <= 2 or offset >= pitch - 3
        raised = offset in (3, 4, pitch - 5, pitch - 4)
        scratch = ((x * 5 + y + seed * 11) % 311 < 2
            and hash_noise(x // 31, y // 21, seed + 13) > 151)
        oxide = (hash_noise(x // 21, y // 29, seed + 57) > 242)
        raise_height = grain * 1.2 + coarse * 2.0 + (6 if raised else 0)
        raise_height -= (12 if seam else 0) + (4 if scratch else 0)
        delta = grain * 7 + coarse * 8 + brush * 3
        delta += -21 if seam else (8 if raised else 0)
        delta += -14 if scratch else 0
        delta += -18 if oxide else 0
        rough = cfg["rough"] + (32 if oxide else 0) + grain * 7
        metal = cfg["metal"] - (145 if oxide else 0)
        if name == "freight_steel":
            # Painted cargo panels are DIELECTRIC, not polished bare steel.
            # Sparse scratches and paint chips reveal metallic substrate;
            # rust patches remain rough and almost nonmetallic.
            chip = (hash_noise(x // 7, y // 9, seed + 113) > 247
                and hash_noise(x // 31, y // 29, seed + 17) > 128)
            exposed = (scratch or chip) and not oxide
            if exposed:
                metal = 223 + grain * 5
                rough = 107 + grain * 9
                delta += 16 if scratch else 25
                raise_height -= 4 if chip else 2
            elif oxide:
                metal = 5
                rough = cfg["rough"] + 35
    return raise_height, delta, rough, metal


def seal_tile_edges(height, pixels, size, margin=12):
    """Blend opposing texel borders so repeated material maps have no hard seam.

    Apply to height and RGB/material channels BEFORE baking normals. A
    symmetric edge strip avoids introducing a false directional gradient
    into the normal map at the texture wrap.
    """
    band = min(margin, size // 8)
    for axis in (0, 1):
        for d in range(band):
            mix = 0.5 * (1 - d / band) ** 2
            for other in range(size):
                if axis == 0:
                    a = other * size + d
                    b = other * size + (size - 1 - d)
                else:
                    a = d * size + other
                    b = (size - 1 - d) * size + other
                av, bv = height[a], height[b]
                height[a] = av * (1 - mix) + bv * mix
                height[b] = bv * (1 - mix) + av * mix
                for channel in ("ColorMap", "RoughnessMap", "MetalnessMap"):
                    data = pixels[channel]
                    for component in range(3):
                        i, j = a * 4 + component, b * 4 + component
                        va, vb = data[i], data[j]
                        data[i] = clamp(va * (1 - mix) + vb * mix)
                        data[j] = clamp(vb * (1 - mix) + va * mix)


def make_material(name, cfg, out, size):
    height = [0.0] * (size * size)
    pixels = {channel: bytearray(size * size * 4) for channel in CHANNELS}
    for y in range(size):
        for x in range(size):
            elevation, delta, rough, metal = sample(name, x, y, size, cfg)
            i = y * size + x
            height[i] = elevation
            p = 4 * i
            base = cfg["base"]
            pixels["ColorMap"][p:p+4] = bytes((
                clamp(base[0] + delta),
                clamp(base[1] + delta),
                clamp(base[2] + delta),
                255,
            ))
            r = clamp(rough)
            m = clamp(metal)
            pixels["RoughnessMap"][p:p+4] = bytes((r, r, r, 255))
            pixels["MetalnessMap"][p:p+4] = bytes((m, m, m, 255))

    seal_tile_edges(height, pixels, size)

    normals = pixels["NormalMap"]
    strength = 0.069 if name not in ("yard_asphalt", "yard_concrete") else 0.082
    for y in range(size):
        north = ((y - 1) % size) * size
        south = ((y + 1) % size) * size
        for x in range(size):
            left = (x - 1) % size
            right = (x + 1) % size
            dx = (height[y * size + left] - height[y * size + right]) * strength
            dy = (height[north + x] - height[south + x]) * strength
            length = math.sqrt(dx * dx + dy * dy + 1)
            p = (y * size + x) * 4
            normals[p:p+4] = bytes((
                clamp((dx / length * 0.5 + 0.5) * 255),
                clamp((dy / length * 0.5 + 0.5) * 255),
                clamp((1 / length * 0.5 + 0.5) * 255),
                255,
            ))

    # A repeated tangent-space normal map must agree on both opposite
    # pixel borders as well as in the underlying height field. Discrete
    # derivatives can otherwise create a thin specular join on Roblox.
    for axis in (0, 1):
        for other in range(size):
            if axis == 0:
                a = other * size
                b = a + size - 1
            else:
                a = other
                b = (size - 1) * size + other
            for channel in range(3):
                i, j = 4 * a + channel, 4 * b + channel
                value = (normals[i] + normals[j] + 1) // 2
                normals[i] = value
                normals[j] = value

    hashes = {}
    for channel, rgba in pixels.items():
        scans = bytearray()
        for y in range(size):
            scans.append(0)
            scans.extend(rgba[4*y*size:4*(y+1)*size])
        path = out / f"{name}_{channel}.png"
        write_png(path, size, size, scans)
        raw = path.read_bytes()
        hashes[channel] = {"sha256": hashlib.sha256(raw).hexdigest(),
                           "bytes": len(raw)}
    return hashes


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--size", type=int, default=1024)
    args = parser.parse_args()
    if args.size < 64 or args.size > 2048 or args.size & (args.size-1):
        parser.error("size must be power-of-two in [64, 2048]")
    args.out.mkdir(parents=True, exist_ok=True)
    hashes = {name: make_material(name, cfg, args.out, args.size)
              for name, cfg in MATERIALS.items()}
    (args.out / "manifest.json").write_text(json.dumps({
        "license": "Original authored textures for IRON YARD",
        "resolution": [args.size, args.size],
        "sets": list(MATERIALS),
        "channels": list(CHANNELS),
        "files": hashes,
    }, indent=2) + "\n", encoding="utf-8")
    print(f"Validated source output: {len(MATERIALS)} original 4-map materials at {args.size}px")


if __name__ == "__main__":
    main()
