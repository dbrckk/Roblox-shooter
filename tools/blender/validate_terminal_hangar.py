"""Offline geometry contracts for the warehouse, portal and crossing skins."""
import argparse
import json
import math
import re
import struct
from pathlib import Path

from validate_terminal_infected import validate

LIMITS={"portal":3500,"shutter":1500,"wall-bay":1000,"roof-bay":600,
        "deck-trim":2000,"ramp-trim":1000,"landing-trim":300,"step-trim":400,
        "title":1800,"direction":350}


def coordinates(path):
    raw=path.read_bytes()
    size=struct.unpack_from("<I",raw,12)[0]
    doc=json.loads(raw[20:20+size])
    primitive=doc["meshes"][0]["primitives"][0]

    def read(index,kind):
        info=doc["accessors"][index]
        view=doc["bufferViews"][info["bufferView"]]
        fmt=struct.Struct(kind)
        start=28+size+info.get("byteOffset",0)+view.get("byteOffset",0)
        step=view.get("byteStride",fmt.size)
        return [fmt.unpack_from(raw,start+i*step) for i in range(info["count"])]

    pos=primitive["attributes"]["POSITION"]
    idx=primitive["indices"]
    assert doc["accessors"][pos]["componentType"]==5126
    verts=read(pos,"<fff")
    faces=read(idx,{5121:"<B",5123:"<H",5125:"<I"}[doc["accessors"][idx]["componentType"]])
    assert len(faces)%3==0
    return verts,[i[0] for i in faces]


def main(directory,repo):
    plan=(repo/"src/shared/SurvivalGatePlan.luau").read_text()
    m=re.search(r"WALL_WIDTH=(\d+),WALL_HEIGHT=(\d+),WIDTH=(\d+),HEIGHT=(\d+),THICKNESS=(\d+)",plan)
    wall_w,wall_h,gap,h,depth=map(float,m.groups())
    catwalk=(repo/"src/shared/CatwalkDeckPlan.luau").read_text()
    number=lambda key:float(re.search(rf"local {key} = ([\d.]+)",catwalk)[1])
    half_depth,top,width=map(number,("deckHalfDepth","deckTopY","rampWidth"))
    ramp_low=float(re.search(r"local bottomZ = ([\d.]+)",catwalk)[1])
    ramp_overlap=float(re.search(r"local topZ = deckHalfDepth - ([\d.]+)",catwalk)[1])
    map_source=(repo/"src/server/MapService.luau").read_text()
    wall_depth=float(re.search(r'"WAREHOUSE / west wall", Vector3.new\(3, 16, ([\d.]+)\)',map_source)[1])
    ramp=math.hypot(ramp_low-half_depth+ramp_overlap,top)
    starter=validate(directory/"TZ-start-arc-near-v1.glb","START",{"ARC_NEAR":[0,0,0]})
    reports={}
    for name,limit in LIMITS.items():
        key=name.upper().replace("-","_")
        file=f"TZ-hangar-{name}-v1.glb"
        path=directory/file
        report=validate(path,"HANGAR",{key:[0,0,0]},max_triangles=limit)
        assert report["atlas_sha256"]==starter["atlas_sha256"]
        assert report["size_bytes"]<240_000
        report.pop("torso_width")
        min_,max_=report.pop("local_bounds")[key]
        report.update(file=file,bounds=[min_,max_])
        reports[name]=report
        if name=="portal":
            assert math.isclose(max_[0]-min_[0],wall_w,abs_tol=.02)
            assert math.isclose(max_[1],wall_h,abs_tol=.02)
            verts,indices=coordinates(path)
            for i in range(0,len(indices),3):
                face=[verts[k] for k in indices[i:i+3]]
                assert (
                    min(x for x,y,z in face)>=gap/2-.002
                    or max(x for x,y,z in face)<=-gap/2+.002
                    or min(y for x,y,z in face)>=h-.002
                    or max(y for x,y,z in face)<=.002
                ),face
        elif name=="shutter":
            assert abs((max_[0]-min_[0])-gap)<=.1
            assert abs(max_[1]-h)<=.02 and abs(min_[1])<=.02
            assert abs((max_[2]-min_[2])-depth)<.3
        elif name=="wall-bay":
            assert abs((max_[0]-min_[0])*6-wall_depth)<.05
            assert abs(max_[1]-wall_h)<=.02
        elif name=="deck-trim":
            assert abs(max_[0]-min_[0]-64)<.6 and abs(max_[2]-min_[2]-2*half_depth)<.6
        elif name=="ramp-trim":
            assert abs(max_[2]-min_[2]-ramp)<.05 and abs(max_[0]-min_[0]-width)<.6
        elif name=="landing-trim":
            assert abs(max_[2]-min_[2]-5)<.05 and abs(max_[0]-min_[0]-5)<.42
        elif name=="step-trim":
            assert abs(max_[0]-min_[0]-18)<.05
        if name.endswith("-trim"):
            assert max_[1]<0,"Trim protrudes above gameplay surface"
    print(json.dumps({"parts":reports,"portal_clearance_studs":[gap,h],
                      "ramp_length_studs":round(ramp,3),"studio_validated":False},indent=2))


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("directory",type=Path)
    p.add_argument("--repo",type=Path,default=Path(__file__).resolve().parents[2])
    args=p.parse_args()
    main(args.directory,args.repo)
