"""Check Blender GLBs against IRON YARD's existing container and crate colliders.

Usage: python tools/blender/check_industrial_fit.py --short A.glb --medium B.glb \
       --tall C.glb --crate D.glb
Checks shape up to uniform scaling and a ground-centered pivot. Does not
validate Roblox import, materials, actual collisions, or visual quality.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import struct
import sys

TARGETS = {"short": (24, 15, 22), "medium": (24, 21, 22),
           "tall": (24, 27, 22), "crate": (9, 3.7, 9)}
MIB = 1024 * 1024
TOLERANCE = 0.02


def vec3(values):
    if (not isinstance(values, list) or len(values) != 3
            or not all(type(v) in (float, int) and math.isfinite(v) for v in values)):
        raise ValueError("invalid three-dimensional coordinates")
    return values


def bounds(raw):
    if len(raw) < 28 or struct.unpack_from("<4sII", raw) != (b"glTF", 2, len(raw)):
        raise ValueError("invalid GLB header")
    size, kind = struct.unpack_from("<I4s", raw, 12)
    if kind != b"JSON" or size % 4 or 28 + size > len(raw):
        raise ValueError("invalid GLB JSON chunk")
    bin_size, bin_kind = struct.unpack_from("<I4s", raw, 20 + size)
    if bin_kind != b"BIN\0" or 28 + size + bin_size != len(raw):
        raise ValueError("invalid GLB BIN chunk")
    doc = json.loads(raw[20:20 + size])
    # Blender's consolidated exports contain one root mesh, with an optional
    # translation. Other scene shapes/transforms need a full scene inspection.
    scene = doc["scenes"][doc.get("scene", 0)]
    roots = scene["nodes"]
    if len(roots) != 1:
        raise ValueError("expected one root mesh node")
    node = doc["nodes"][roots[0]]
    if ("mesh" not in node or node.get("children") or "skin" in node
            or any(key in node for key in ("matrix", "rotation", "scale"))):
        raise ValueError("expected a static mesh with translation only")
    translation = vec3(node.get("translation", [0, 0, 0]))
    primitives = doc["meshes"][node["mesh"]]["primitives"]
    if not primitives:
        raise ValueError("mesh has no primitives")
    lows, highs = [], []
    for primitive in primitives:
        if primitive.get("targets"):
            raise ValueError("morph targets are not supported")
        accessor = doc["accessors"][primitive["attributes"]["POSITION"]]
        lo, hi = vec3(accessor["min"]), vec3(accessor["max"])
        if any(a > b for a, b in zip(lo, hi)):
            raise ValueError("inverted POSITION bounds")
        lows.append(lo)
        highs.append(hi)
    return ([min(v[i] for v in lows) + translation[i] for i in range(3)],
            [max(v[i] for v in highs) + translation[i] for i in range(3)])


def inspect(path, target):
    with path.open("rb") as file:
        raw = file.read(8 * MIB + 1)
    if len(raw) > 8 * MIB:
        raise ValueError("GLB exceeds 8 MiB")
    lo, hi = bounds(raw)
    size = [b - a for a, b in zip(lo, hi)]
    if not all(math.isfinite(v) and v > 0 for v in size):
        raise ValueError("degenerate mesh bounds")
    scale = target[0] / size[0]
    if not math.isfinite(scale):
        raise ValueError("invalid uniform scale")
    ratio_error = [abs(v * scale / t - 1) for v, t in zip(size, target)]
    pivot_error = [abs(lo[0] + hi[0]) / (2 * size[0]), abs(lo[1]) / size[1],
                   abs(lo[2] + hi[2]) / (2 * size[2])]
    if not all(math.isfinite(v) for v in ratio_error + pivot_error):
        raise ValueError("nonfinite fit measurement")
    return {"file": path.name, "sha256": hashlib.sha256(raw).hexdigest(),
            "size_bytes": len(raw), "size_glb_xyz": size,
            "target_studs_xyz": target, "uniform_scale": scale,
            "fit_error_xyz": ratio_error, "pivot_error_xyz": pivot_error,
            "passes": max(ratio_error + pivot_error) <= TOLERANCE}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for slot in TARGETS:
        parser.add_argument("--" + slot, type=Path, required=True)
    args = parser.parse_args()
    rows = {}
    seen = set()
    for slot, target in TARGETS.items():
        path = getattr(args, slot)
        try:
            row = inspect(path, target)
            if row["sha256"] in seen:
                row.update(passes=False, error="same GLB reused in more than one slot")
            seen.add(row["sha256"])
        except (OSError, ValueError, KeyError, TypeError, IndexError, OverflowError) as exc:
            row = {"file": path.name, "error": str(exc), "passes": False}
        rows[slot] = row
    print(json.dumps({"tolerance": TOLERANCE, "slots": rows}, indent=2, allow_nan=False))
    return 0 if all(row["passes"] for row in rows.values()) else 1


if __name__ == "__main__":
    sys.exit(main())
