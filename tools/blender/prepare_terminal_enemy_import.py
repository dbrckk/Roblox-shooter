"""Add four removable calibration cubes to the authored Terminal Zero GLBs.

The original art remains untouched. The extra meshes make scale and orientation
measurable after local Studio import, independently of importer pivot settings.
"""
import argparse
import hashlib
import json
import struct
from pathlib import Path

NAMES={"WALKER":"TZ-walker-v1.glb","SPRINTER":"TZ-sprinter-v1.glb",
       "BRUISER":"TZ-bruiser-v1.glb","BREAKER":"TZ-Brise-quai-v1.glb","PHASER":"TZ-phaser-v1.glb"}
OBJECTIVES={kind:f"TZ-{kind.lower()}-v1.glb" for kind in ("RELAY","BEACON","MARKER")}
STATIONS={kind:f"TZ-{kind.lower()}-v1.glb" for kind in ("AID","ARMOR","SUPPLY")}
ORIGIN=(10,0,0)
AXES={"O":ORIGIN,"X":(14,0,0),"Y":(10,4,0),"Z":(10,0,4)}
PARTS={"TORSO","HEAD","LEFT_ARM","RIGHT_ARM","LEFT_LEG","RIGHT_LEG"}
POINTS=[(-.25,-.25,-.25),(.25,-.25,-.25),(.25,.25,-.25),(-.25,.25,-.25),
        (-.25,-.25,.25),(.25,-.25,.25),(.25,.25,.25),(-.25,.25,.25)]
INDEX=[0,2,1,0,3,2, 4,5,6,4,6,7, 0,1,5,0,5,4, 3,7,6,3,6,2,
       0,4,7,0,7,3, 1,2,6,1,6,5]


def parse(raw):
    magic,version,length=struct.unpack_from("<4sII",raw,0)
    assert (magic,version,length)==(b"glTF",2,len(raw))
    size,tag=struct.unpack_from("<I4s",raw,12)
    assert tag==b"JSON"
    doc=json.loads(raw[20:20+size])
    n,tag=struct.unpack_from("<I4s",raw,20+size)
    assert tag==b"BIN\0" and len(raw)==28+size+n
    return doc,raw[28+size:]


def padded(raw, char):
    return raw+char*(-len(raw)%4)


def prepare(raw,kind,parts=PARTS):
    doc,data=parse(raw)
    root=doc["scenes"][doc.get("scene",0)]["nodes"]
    assert {doc["nodes"][i]["name"] for i in root}=={f"TZ_{kind}_{part}" if part else f"TZ_{kind}" for part in parts}
    assert len(doc["buffers"])==1 and not doc["buffers"][0].get("uri")
    views,accessors=doc["bufferViews"],doc["accessors"]
    material=len(doc["materials"])
    doc["materials"].append({"name":"TEMP / calibration only","pbrMetallicRoughness":{
        "baseColorFactor":[1,.18,.72,1],"roughnessFactor":.5,"metallicFactor":0}})
    a=len(accessors)
    pos=struct.pack("<24f",*(c for pt in POINTS for c in pt))
    ind=struct.pack("<36H",*INDEX)
    for payload,target,fmt,count,typ,bounds in (
        (pos,34962,5126,8,"VEC3",{"min":[-.25]*3,"max":[.25]*3}),
        (ind,34963,5123,36,"SCALAR",{"min":[0],"max":[7]})):
        view=len(views)
        views.append({"buffer":0,"byteOffset":len(data),"byteLength":len(payload),"target":target})
        accessors.append({"bufferView":view,"componentType":fmt,"count":count,"type":typ,**bounds})
        data+=payload
    # Distinct named mesh records are deliberate, even when they share geometry.
    for axis,point in AXES.items():
        name=f"TZ_CAL_{axis}"
        m=len(doc["meshes"])
        doc["meshes"].append({"name":name,"primitives":[{
            "attributes":{"POSITION":a},"indices":a+1,"material":material}]})
        root.append(len(doc["nodes"]))
        doc["nodes"].append({"name":name,"mesh":m,"translation":point})
    doc["buffers"][0]["byteLength"]=len(data)
    j=padded(json.dumps(doc,separators=(",",":")).encode(),b" ")
    out=struct.pack("<4sIIII",b"glTF",2,28+len(j)+len(data),len(j),0x4E4F534A)
    out+=j+struct.pack("<I4s",len(data),b"BIN\0")+data
    check,buffer=parse(out)
    assert buffer.startswith(parse(raw)[1])
    assert len(check["scenes"][check.get("scene",0)]["nodes"])==len(parts)+4
    return out


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--source",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    mode=p.add_mutually_exclusive_group()
    mode.add_argument("--objectives",action="store_true",help="Pack the relay, beacon and perimeter marker")
    mode.add_argument("--stations",action="store_true",help="Pack aid, armor and supply stations")
    args=p.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    hashes={}
    files=STATIONS if args.stations else OBJECTIVES if args.objectives else NAMES
    parts={"BODY","LENS"} if args.stations or args.objectives else PARTS
    for kind,name in files.items():
        raw=(args.source/name).read_bytes()
        out=prepare(raw,kind,parts)
        name=f"TZ-{kind}-STUDIO.glb"
        (args.out/name).write_bytes(out)
        hashes[name]={"source_sha256":hashlib.sha256(raw).hexdigest(),
                      "studio_sha256":hashlib.sha256(out).hexdigest()}
    (args.out/"CALIBRATION.json").write_text(json.dumps(hashes,indent=2)+"\n")
    print(f"PASS: {len(files)} calibrated import GLBs, {len(parts)} original groups + four removable markers each")
