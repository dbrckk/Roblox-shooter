"""Static objective mesh checks; does not claim Studio import or collision tests."""
import hashlib
import json
import math
import struct
import sys
from pathlib import Path

PROFILES={"RELAY":(900,2.5,4.05,1.81),"BEACON":(850,2.65,4.38,1.61),"MARKER":(500,.84,1.74,.84)}
STATIONS={"AID":(720,4.4,3.04,2.14),"ARMOR":(820,4.4,3.04,2.14),"SUPPLY":(900,4.4,3.04,2.14)}
MODULES={"COIL":(900,1.75,2.0,1.72),"FROST":(720,1.87,2.2,1.73),"MEDIC":(650,1.68,1.85,1.55)}


def verify(file,kind,config):
    raw=file.read_bytes()
    magic,version,total=struct.unpack_from("<4sII",raw,0)
    assert (magic,version,total)==(b"glTF",2,len(raw))
    size,tag=struct.unpack_from("<I4s",raw,12)
    assert tag==b"JSON"
    doc=json.loads(raw[20:20+size])
    bin_size,tag=struct.unpack_from("<I4s",raw,20+size)
    assert tag==b"BIN\0" and total==28+size+bin_size
    assert len(doc["buffers"])==1 and not doc["buffers"][0].get("uri")
    assert 0<=bin_size-doc["buffers"][0]["byteLength"]<=3
    assert all(v.get("byteOffset",0)+v["byteLength"]<=bin_size for v in doc["bufferViews"])
    assert len(doc["nodes"])==len(doc["meshes"])==len(doc["materials"])==2 and len(doc["images"])==1
    image=doc["images"][0]
    assert image.get("mimeType")=="image/png" and "uri" not in image
    v=doc["bufferViews"][image["bufferView"]]
    start=28+size+v.get("byteOffset",0)
    png=raw[start:start+v["byteLength"]]
    assert png[:8]==b"\x89PNG\r\n\x1a\n" and png[12:16]==b"IHDR"
    assert struct.unpack_from(">II",png,16)==(128,128)
    assert len(doc["textures"])==1 and doc["textures"][0]["source"]==0
    assert not doc.get("animations") and not doc.get("skins")
    expected={f"TZ_{kind}_BODY",f"TZ_{kind}_LENS"}
    assert {node["name"] for node in doc["nodes"]}==expected
    triangles=0
    lo=[math.inf]*3
    hi=[-math.inf]*3
    for node in doc["nodes"]:
        translation=node.get("translation",[0,0,0])
        assert all(math.isfinite(x) for x in translation)
        assert not node.get("rotation") and not node.get("scale") and not node.get("children")
        mesh=doc["meshes"][node["mesh"]]["primitives"]
        assert len(mesh)==1
        primitive=mesh[0]
        assert primitive.get("mode",4)==4
        material=doc["materials"][primitive["material"]]
        attrs=primitive["attributes"]
        assert {"POSITION","NORMAL"}.issubset(attrs)
        if node["name"].endswith("_BODY"):
            assert translation==[0,0,0] and "TEXCOORD_0" in attrs
            assert material["pbrMetallicRoughness"]["baseColorTexture"]["index"]==0
        else:
            assert translation[1]>0 and max(material.get("emissiveFactor",[0]))>0
        accessor=doc["accessors"][primitive["indices"]]
        assert accessor["type"]=="SCALAR" and accessor["count"]>0 and accessor["count"]%3==0
        triangles+=accessor["count"]//3
        coords=doc["accessors"][attrs["POSITION"]]
        assert all(math.isfinite(x) for x in coords["min"]+coords["max"])
        for i in range(3):
            lo[i]=min(lo[i],coords["min"][i]+translation[i])
            hi[i]=max(hi[i],coords["max"][i]+translation[i])
    dims=[round(b-a,3) for a,b in zip(lo,hi)]
    assert triangles<=config[0] and abs(lo[1])<.001
    assert all(value<=limit for value,limit in zip(dims,config[1:])),(kind,dims)
    return {"size_bytes":len(raw),"triangles":triangles,"primitives":2,
            "dimensions_xyz":dims,"sha256":hashlib.sha256(raw).hexdigest(),
            "atlas_sha256":hashlib.sha256(png).hexdigest(),"base_y":round(lo[1],5)}


directory=Path(sys.argv[1])
profiles=MODULES if "--modules" in sys.argv[2:] else STATIONS if "--stations" in sys.argv[2:] else PROFILES
reports={kind:verify(directory/f"TZ-{kind.lower()}-v1.glb",kind,c) for kind,c in profiles.items()}
assert len({r["atlas_sha256"] for r in reports.values()})==1
print(json.dumps({"assets":reports,"studio_validated":False},indent=2))
