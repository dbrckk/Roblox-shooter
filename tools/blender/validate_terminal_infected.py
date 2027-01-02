"""Verify the mobile-oriented infected export contract without Roblox Studio."""
import hashlib
import json
import math
import struct
import sys
from pathlib import Path

ANCHORS={
    "TORSO": [0,3,0], "HEAD": [0,4.5,0],
    "LEFT_ARM": [-1.5,3,0], "RIGHT_ARM": [1.5,3,0],
    "LEFT_LEG": [-.5,1,0], "RIGHT_LEG": [.5,1,0],
}
PROFILES=("WALKER","SPRINTER","BRUISER")


def validate(path, kind, anchors=ANCHORS, max_triangles=2000):
    raw=path.read_bytes()
    magic,version,total=struct.unpack_from("<4sII",raw,0)
    assert magic==b"glTF" and version==2 and total==len(raw)
    size,tag=struct.unpack_from("<I4s",raw,12)
    assert tag==b"JSON"
    doc=json.loads(raw[20:20+size])
    bin_size,bin_tag=struct.unpack_from("<I4s",raw,20+size)
    assert bin_tag==b"BIN\0" and total==28+size+bin_size
    assert len(doc["buffers"])==1 and not doc["buffers"][0].get("uri")
    assert 0<=bin_size-doc["buffers"][0]["byteLength"]<=3
    assert not doc.get("animations") and not doc.get("skins")
    views=doc["bufferViews"]
    assert all(v.get("byteOffset",0)+v["byteLength"]<=bin_size for v in views)
    assert len(doc["images"])==len(doc["materials"])==len(doc["textures"])==1
    image=doc["images"][0]
    assert image.get("mimeType")=="image/png" and "uri" not in image
    v=views[image["bufferView"]]
    start=28+size+v.get("byteOffset",0)
    png=raw[start:start+v["byteLength"]]
    assert png[:8]==b"\x89PNG\r\n\x1a\n" and png[12:16]==b"IHDR"
    assert struct.unpack_from(">II",png,16)==(128,128)
    assert doc["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]==0
    assert doc["textures"][0]["source"]==0
    assert len(doc["meshes"])==len(doc["nodes"])==len(anchors)
    nodes={n["name"]:n for n in doc["nodes"]}
    assert set(nodes)=={f"TZ_{kind}_{part}" for part in anchors}
    triangles=0
    torso_width=0
    bounds={}
    for part,anchor in anchors.items():
        node=nodes[f"TZ_{kind}_{part}"]
        assert all(math.isclose(a,b,abs_tol=1e-6) for a,b in zip(node.get("translation",[0,0,0]),anchor,strict=True))
        assert not any(key in node for key in ("children","matrix","rotation","scale"))
        group=doc["meshes"][node["mesh"]]["primitives"]
        assert len(group)==1 and group[0]["material"]==0 and group[0].get("mode",4)==4
        primitive=group[0]
        attrs=primitive["attributes"]
        assert {"POSITION","NORMAL","TEXCOORD_0"}.issubset(attrs)
        indexes=doc["accessors"][primitive["indices"]]
        assert indexes["type"]=="SCALAR" and indexes["count"]>0 and indexes["count"]%3==0
        triangles+=indexes["count"]//3
        coords=doc["accessors"][attrs["POSITION"]]
        assert all(math.isfinite(x) for x in coords["min"]+coords["max"])
        assert all(lo<hi for lo,hi in zip(coords["min"],coords["max"]))
        bounds[part]=[coords["min"],coords["max"]]
        if part=="TORSO":
            torso_width=coords["max"][0]-coords["min"][0]
    assert 0<triangles<=max_triangles
    return {"size_bytes":len(raw),"triangles":triangles,"primitives":len(anchors),"local_bounds":bounds,
            "torso_width":round(torso_width,3),"sha256":hashlib.sha256(raw).hexdigest(),
            "atlas_sha256":hashlib.sha256(png).hexdigest()}


if __name__=="__main__":
    directory=Path(sys.argv[1])
    reports={kind:validate(directory/f"TZ-{kind.lower()}-v1.glb",kind) for kind in PROFILES}
    assert len({r["atlas_sha256"] for r in reports.values()})==1
    assert reports["SPRINTER"]["torso_width"]<reports["WALKER"]["torso_width"]<reports["BRUISER"]["torso_width"]
    print(json.dumps({"profiles":reports,"studio_validated":False},indent=2))
