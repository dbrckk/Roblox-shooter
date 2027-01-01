"""Read-only validation of the offline V3 GLB package."""
import hashlib
import json
import struct
import sys
from pathlib import Path

def require(condition, message):
    if not condition:
        raise ValueError(message)

def validate(root):
    catalog = json.loads((root / "catalog.json").read_text())
    expected = {"iy_v3_"+k+".glb" for k in ("barricade","crate","container","gantry","duct","facade")}
    rows = catalog["assets"]
    require(catalog["schema_version"] == 3 and len(rows) == 6 and {r["file"] for r in rows} == expected, "catalog mismatch")
    for row in rows:
        name = row["file"]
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
                require(view["buffer"] == 0 and view.get("byteOffset",0)+view["byteLength"] <= binary_length, name+": embedded texture")
        print(name, tris, len(raw), "PASS")
    print("V3_VALIDATED: 6 GLBs")

if __name__ == "__main__":
    validate(Path(sys.argv[1]))
