"""Offline R6, geometry envelope and texture policy for the Phaser."""
import json
import sys
from pathlib import Path

from validate_terminal_infected import ANCHORS, validate


def main(path):
    report=validate(path,"PHASER",max_triangles=2600)
    assert report["size_bytes"]<200_000
    floor=min(low[1]+ANCHORS[key][1] for key,(low,_) in report["local_bounds"].items())
    top=max(high[1]+ANCHORS[key][1] for key,(_,high) in report["local_bounds"].items())
    assert abs(floor)<1e-4 and 5.6<top<5.9
    for low,high in report["local_bounds"].values():
        assert all(.012<hi-lo<3.4 and abs((lo+hi)/2)<1.65 for lo,hi in zip(low,high))
    report.update(height=round(top,3),studio_validated=False)
    print(json.dumps(report,indent=2))


if __name__=="__main__":
    main(Path(sys.argv[1]))
