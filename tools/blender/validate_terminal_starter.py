"""Verify starter prop pairs, pivot parity, and silhouette envelopes offline."""
import json
import sys
from pathlib import Path

from validate_terminal_infected import validate


def main(directory):
    report={}
    for name in ("arc","veille","balise-main"):
        variants={}
        for lod,limit in (("near",1700),("far",850)):
            tag=name.replace("-","_").upper()+"_"+lod.upper()
            filename=f"TZ-start-{name}-{lod}-v1.glb"
            v=validate(directory/filename,"START",{tag:[0,0,0]},max_triangles=limit)
            v["file"]=filename
            v["bounds"]=v.pop("local_bounds")[tag]
            v.pop("torso_width")
            assert v["size_bytes"] < 125_000
            variants[lod]=v
        near,far=variants["near"],variants["far"]
        assert far["triangles"] <= .75*near["triangles"]
        assert far["size_bytes"] < near["size_bytes"]
        for n,f in zip(near["bounds"],far["bounds"],strict=True):
            assert all(abs(n[i]-f[i])<.09 for i in range(3)),(name,n,f)
        assert near["bounds"][0][2]<0<near["bounds"][1][2]
        report[name]=variants
    assert len({v["atlas_sha256"] for pair in report.values() for v in pair.values()})==1
    print(json.dumps({"starter_props":report,"studio_validated":False},indent=2))


if __name__=="__main__":
    main(Path(sys.argv[1]))
