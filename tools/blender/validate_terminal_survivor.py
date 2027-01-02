"""Check pivots, geometry envelopes, and shared texture for Terminal Zero's player art."""
import json
import sys
from pathlib import Path

from validate_terminal_infected import ANCHORS, validate


def main(directory):
    operator = validate(directory/"TZ-operator-v1.glb", "OPERATOR", max_triangles=3200)
    view = validate(directory/"TZ-view-arms-v1.glb", "VIEW",
                    {"LEFT": [-.44,0,0], "RIGHT": [.44,0,0]}, max_triangles=1000)
    assert operator["atlas_sha256"] == view["atlas_sha256"]
    assert operator["size_bytes"] < 250_000 and view["size_bytes"] < 80_000

    def extent(report, pivots, axis):
        return [
            op(a[axis]+report["local_bounds"][part][i][axis] for part,a in pivots.items())
            for i,op in enumerate((min,max))
        ]

    ymin,ymax = extent(operator, ANCHORS, 1)
    assert abs(ymin) < 1e-5 and 5.0 < ymax < 5.4
    for low,high in view["local_bounds"].values():
        assert -.70 < low[2] < -.57 and .34 < high[2] < .45
        assert all(lo < 0 < hi for lo, hi in zip(low,high))
    print(json.dumps({"operator":operator,"view_arms":view,"studio_validated":False},indent=2))


if __name__=="__main__":
    main(Path(sys.argv[1]))
