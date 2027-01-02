"""Offline v1 contract; does not certify Roblox Studio import or performance."""
import hashlib
import json
import math
import struct
import sys
from pathlib import Path

path = Path(sys.argv[1])
raw = path.read_bytes()
magic, version, total = struct.unpack_from("<4sII", raw, 0)
assert magic == b"glTF" and version == 2 and total == len(raw)
size, kind = struct.unpack_from("<I4s", raw, 12)
assert kind == b"JSON"
doc = json.loads(raw[20:20+size])
actual, bin_kind = struct.unpack_from("<I4s", raw, 20+size)
assert bin_kind == b"BIN\0" and 28+size+actual == total
assert len(doc["buffers"]) == 1 and not doc["buffers"][0].get("uri")
assert 0 <= actual-doc["buffers"][0]["byteLength"] <= 3
assert not doc.get("images") and not doc.get("animations") and not doc.get("skins")
assert all(v.get("byteOffset",0)+v["byteLength"]<=actual for v in doc["bufferViews"])
expected = {
    "TZ_BREAKER_TORSO": [0,3,0], "TZ_BREAKER_HEAD": [0,4.5,0],
    "TZ_BREAKER_LEFT_ARM": [-1.5,3,0], "TZ_BREAKER_RIGHT_ARM": [1.5,3,0],
    "TZ_BREAKER_LEFT_LEG": [-.5,1,0], "TZ_BREAKER_RIGHT_LEG": [.5,1,0],
}
nodes = {n["name"]: n for n in doc["nodes"]}
assert len(nodes)==len(doc["nodes"])==len(doc["meshes"])==6 and set(nodes)==set(expected)
counts = {}
primitives = 0
for name, anchor in expected.items():
    node = nodes[name]
    assert node.get("translation")==anchor and not node.get("children")
    count = 0
    for p in doc["meshes"][node["mesh"]]["primitives"]:
        assert p.get("mode",4)==4 and "NORMAL" in p["attributes"]
        assert 0<=p["material"]<len(doc["materials"])
        accessor = doc["accessors"][p["indices"]]
        positions = doc["accessors"][p["attributes"]["POSITION"]]
        assert accessor["type"]=="SCALAR" and accessor["count"]>0 and accessor["count"]%3==0
        assert positions["type"]=="VEC3" and all(math.isfinite(x) for x in positions["min"]+positions["max"])
        count += accessor["count"]//3
        primitives += 1
    counts[name] = count
assert 0<sum(counts.values())<=3600 and primitives<=36
print(json.dumps({
    "test":"GLB header, embedded buffers, six pivot positions, normals, triangles and materials",
    "sha256":hashlib.sha256(raw).hexdigest(),
    "size_bytes":len(raw), "triangles":sum(counts.values()),
    "triangles_by_group":counts, "material_primitives":primitives,
    "studio_validated":False
},indent=2))
