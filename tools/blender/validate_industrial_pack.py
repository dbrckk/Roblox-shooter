"""Validate every GLB in the V2 catalog without Blender or network access."""
import argparse
import hashlib
import json
import struct
from pathlib import Path

def validate(root):
    catalog=json.loads((root/"catalog.json").read_text())
    expected={"iy_v2_"+x for x in ("barricade","crate","container","gantry","duct","facade")}
    rows=catalog["assets"]
    if catalog["schema_version"]!=2 or len(rows)!=6 or {r["asset_name"] for r in rows}!=expected:
        raise ValueError("Invalid catalog membership")
    for row in rows:
        name=row["asset_name"]
        if row["file"]!=name+".glb" or row["status"]!="generated_not_uploaded" or row["roblox_asset_id"] is not None:
            raise ValueError(name+": invalid metadata")
        raw=(root/row["file"]).read_bytes()
        if len(raw)!=row["size_bytes"] or hashlib.sha256(raw).hexdigest()!=row["sha256"]:
            raise ValueError(name+": integrity mismatch")
        if struct.unpack_from("<4sII",raw)!=(b"glTF",2,len(raw)):
            raise ValueError(name+": invalid GLB header")
        length,kind=struct.unpack_from("<I4s",raw,12)
        if kind!=b"JSON" or 20+length>len(raw):
            raise ValueError(name+": invalid JSON chunk")
        doc=json.loads(raw[20:20+length])
        if not doc.get("meshes") or not doc.get("materials"):
            raise ValueError(name+": missing geometry or materials")
        tris=0
        for mesh in doc["meshes"]:
            for primitive in mesh["primitives"]:
                if primitive.get("mode",4)!=4:
                    raise ValueError(name+": non-triangle primitive")
                idx=primitive.get("indices",primitive["attributes"]["POSITION"])
                count=doc["accessors"][idx]["count"]
                if count%3: raise ValueError(name+": malformed triangles")
                tris+=count//3
        if not 0<tris<=5000 or tris!=row["triangles"]:
            raise ValueError(name+": triangle mismatch or budget exceeded")
        if json.loads((root/(name+".manifest.json")).read_text())!=row:
            raise ValueError(name+": manifest mismatch")
        print(f"{name}: PASS ({tris} triangles)")
    print("PACK_VALIDATED: 6 assets")
if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("directory",type=Path)
    validate(p.parse_args().directory)
