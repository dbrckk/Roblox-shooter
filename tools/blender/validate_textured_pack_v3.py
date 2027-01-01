"""Read-only validation of the offline V3 GLB package."""
import argparse
import hashlib
import json
import struct
from pathlib import Path

from check_industrial_fit import TARGETS, inspect

def require(condition, message):
    if not condition:
        raise ValueError(message)

def validate(root, fitted=False, pallets=False):
    if pallets:
        targets = dict.fromkeys(('wrapped_freight', 'steel_cage'), TARGETS['crate'])
        catalog = json.loads((root / 'pallet-catalog.json').read_text())
        require(set(catalog) == set(targets), 'pallet catalog slot mismatch')
        rows = [catalog[slot] for slot in targets]
        for slot, row in zip(targets, rows):
            name = f'iy_v3_fitted_{slot}.glb'
            require(row['file'] == name and tuple(row['target_studs_xyz']) == targets[slot],
                    f'{slot}: unexpected filename or target dimensions')
            require(inspect(root / name, targets[slot])['passes'], f'{slot}: fit check failed')
    elif fitted:
        catalog = json.loads((root / "fit-catalog.json").read_text())
        require(set(catalog) == set(TARGETS), "fitted catalog slot mismatch")
        rows = [catalog[slot] for slot in TARGETS]
        for slot, row in zip(TARGETS, rows):
            require(row["file"] == f"iy_v3_fitted_{slot}.glb"
                    and tuple(row["target_studs_xyz"]) == TARGETS[slot],
                    f"{slot}: unexpected filename or target dimensions")
    else:
        catalog = json.loads((root / "catalog.json").read_text())
        expected = {"iy_v3_"+k+".glb" for k in ("barricade","crate","container","gantry","duct","facade")}
        rows = catalog["assets"]
        require(catalog["schema_version"] == 3 and len(rows) == 6 and {r["file"] for r in rows} == expected, "catalog mismatch")
    for row in rows:
        name = row["file"]
        require((root/name).stat().st_size <= 8*1024*1024, name+": size limit")
        raw = (root/name).read_bytes()
        require(len(raw) == row["size_bytes"] <= 8*1024*1024, name+": size")
        require(hashlib.sha256(raw).hexdigest() == row["sha256"], name+": hash")
        require(struct.unpack_from("<4sII",raw) == (b"glTF",2,len(raw)), name+": header")
        length, kind = struct.unpack_from("<I4s",raw,12)
        require(kind == b"JSON" and 20+length+8 <= len(raw), name+": JSON chunk")
        doc = json.loads(raw[20:20+length])
        binary_length, binary_kind = struct.unpack_from("<I4s",raw,20+length)
        require(binary_kind == b"BIN\x00" and 28+length+binary_length == len(raw), name+": binary chunk")
        require(len(doc["meshes"]) == 1, name+": mesh consolidation")
        tris = 0
        used_materials = set()
        materials = doc.get("materials", [])
        for mesh in doc["meshes"]:
            for primitive in mesh["primitives"]:
                require(primitive.get("mode",4)==4, name+": primitive mode")
                index = primitive.get("material")
                require(type(index) is int and 0 <= index < len(materials), name+": missing primitive material")
                require("TEXCOORD_0" in primitive.get("attributes", {}), name+": missing UVs")
                used_materials.add(index)
                count = doc["accessors"][primitive["indices"]]["count"]
                require(count % 3 == 0, name+": triangle indices")
                tris += count//3
        require(0 < tris == row["triangles"] <= 5000, name+": triangle budget")
        for index in sorted(used_materials):
            material = materials[index]
            pbr = material["pbrMetallicRoughness"]
            for info in (pbr["baseColorTexture"],pbr["metallicRoughnessTexture"],material["normalTexture"]):
                img = doc["images"][doc["textures"][info["index"]]["source"]]
                view = doc["bufferViews"][img["bufferView"]]
                offset = view.get("byteOffset", 0)
                size = view["byteLength"]
                require(view["buffer"] == 0 and 0 <= offset < offset + size <= binary_length,
                        name+": embedded texture")
                start = 28 + length + offset
                # Blender packs these images as PNG or JPEG; reject empty,
                # mislabeled or external textures rather than silently accepting them.
                signatures = {"image/png": b"\x89PNG\r\n\x1a\n", "image/jpeg": b"\xff\xd8\xff"}
                signature = signatures.get(img.get("mimeType"))
                require("uri" not in img and signature is not None
                        and size >= len(signature)
                        and raw.startswith(signature, start), name+": texture signature")
        print(name, tris, len(raw), "PASS")
    print(f"V3_VALIDATED: {len(rows)} GLBs")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--fitted", action="store_true")
    mode.add_argument("--pallets", action="store_true")
    args = parser.parse_args()
    validate(args.root, fitted=args.fitted, pallets=args.pallets)
