"""Reject any crossing mesh that intrudes on the physical traversal opening."""
import argparse
import json
import re
from pathlib import Path

from validate_terminal_hangar import coordinates
from validate_terminal_infected import validate

PARTS=("west-frame","west-inset","east-frame","east-inset")


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("directory",type=Path)
    args=parser.parse_args()
    source=Path(__file__).resolve().parents[2]/"src/shared/SurvivalYardPassages.luau"
    plan=source.read_text()
    def number(key):
        return float(re.search(rf"Plan\.{key}=([\d.]+)",plan)[1])
    width,height=number("CLEAR_WIDTH"),number("CLEAR_HEIGHT")
    reports={}
    for part in PARTS:
        path=args.directory/f"TZ-crossing-{part}-v1.glb"
        tag=part.upper().replace("-","_")
        result=validate(path,"CROSSING",{tag:[0,0,0]},max_triangles=2600)
        low,high=result.pop("local_bounds")[tag]
        assert result["size_bytes"]<210_000
        assert low[0]>=-7.5 and high[0]<=7.5 and low[1]>=-.002 and high[1]<=10.05
        assert low[2]>=-7.8 and high[2]<=7.8
        verts,faces=coordinates(path)
        # Entire triangles, not just individual vertices, must lie on the same permitted face.
        for i in range(0,len(faces),3):
            tri=[verts[k] for k in faces[i:i+3]]
            assert min(x for x,y,z in tri)>=width/2-.002 or max(x for x,y,z in tri)<=-width/2+.002 or min(y for x,y,z in tri)>=height-.002,tri
        result.update(bounds=[low,high],file=path.name)
        reports[part]=result
    for part in ("frame","inset"):
        assert reports[f"west-{part}"]["bounds"]==reports[f"east-{part}"]["bounds"]
        assert reports[f"west-{part}"]["sha256"]!=reports[f"east-{part}"]["sha256"]
    assert len({row["atlas_sha256"] for row in reports.values()})==1
    print(json.dumps({"clearance_studs":[width,height],"studio_validated":False,"parts":reports},indent=2))


if __name__=="__main__":
    main()
