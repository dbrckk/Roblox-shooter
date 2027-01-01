"""Validate the five supply prop pairs and the shared starter palette."""
import json
import sys
from pathlib import Path

from validate_terminal_infected import validate


SLOTS={
    "ronde":"Revolver", "mistral":"VectorSMG", "onde":"Shotgun",
    "prisme":"Marksman", "horizon":"Sniper",
}


def main(directory):
    starter=validate(directory/"TZ-start-arc-near-v1.glb","START",
                     {"ARC_NEAR":[0,0,0]},max_triangles=1700)
    report={}
    for name,equipment in SLOTS.items():
        pair={}
        for lod,limit in (("near",1500),("far",700)):
            tag=name.upper()+"_"+lod.upper()
            filename=f"TZ-rack-{name}-{lod}-v1.glb"
            v=validate(directory/filename,"RACK",{tag:[0,0,0]},max_triangles=limit)
            assert v["atlas_sha256"]==starter["atlas_sha256"]
            assert v["size_bytes"]<125_000
            v["file"]=filename
            v["bounds"]=v.pop("local_bounds")[tag]
            v.pop("torso_width")
            pair[lod]=v
        near,far=pair["near"],pair["far"]
        assert far["triangles"] <= .65*near["triangles"]
        assert far["size_bytes"] < near["size_bytes"]
        for n,f in zip(near["bounds"],far["bounds"],strict=True):
            assert all(abs(n[i]-f[i])<.09 for i in range(3)),(name,n,f)
        assert near["bounds"][0][2]<0<near["bounds"][1][2]
        report[name]={"existing_slot":equipment,**pair}

    print(json.dumps({"supply_props":report,"studio_validated":False},indent=2))


if __name__=="__main__":
    main(Path(sys.argv[1]))
