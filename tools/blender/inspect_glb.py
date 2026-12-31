#!/usr/bin/env python3
"""Read GLB 2.0 and report canonical scene/material structure for review.

No network, no Roblox credentials, no third-party dependencies.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys

def inspect(path):
    raw = Path(path).read_bytes()
    if len(raw) < 20:
        raise ValueError("GLB too short")
    magic, version, length = struct.unpack_from("<4sII", raw)
    if magic != b"glTF" or version != 2 or length != len(raw):
        raise ValueError("invalid GLB header")
    chunks = []
    pos = 12
    while pos < len(raw):
        if pos + 8 > len(raw):
            raise ValueError("truncated chunk header")
        size, kind = struct.unpack_from("<I4s", raw, pos)
        pos += 8
        if size % 4 or pos + size > len(raw):
            raise ValueError("invalid chunk size")
        chunks.append((kind, raw[pos:pos + size]))
        pos += size
    if not chunks or chunks[0][0] != b"JSON":
        raise ValueError("missing JSON chunk")
    gltf = json.loads(chunks[0][1])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    nodes = gltf.get("nodes", [])
    summary = {
        "meshes": len(meshes),
        "primitives": sum(len(m.get("primitives", [])) for m in meshes),
        "materials": [m.get("name", "") for m in materials],
        "nodes": len(nodes),
        "mesh_names": sorted(m.get("name", "") for m in meshes),
        "scene_roots": [gltf.get("scenes", [])[i].get("nodes", [])
                        for i in range(len(gltf.get("scenes", [])))],
    }
    canonical = json.dumps(summary, sort_keys=True, separators=(",", ":")).encode()
    return {"file_sha256": hashlib.sha256(raw).hexdigest(),
            "structure_sha256": hashlib.sha256(canonical).hexdigest(), **summary}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("glb", nargs="+")
    args = parser.parse_args()
    results = [inspect(path) for path in args.glb]
    for path, result in zip(args.glb, results):
        print(json.dumps({"path": path, **result}, sort_keys=True))
    if len(results) > 1:
        comparable = [r["structure_sha256"] for r in results]
        print(json.dumps({"structure_matches": len(set(comparable)) == 1,
                          "binary_matches": len({r["file_sha256"] for r in results}) == 1}))
        if len(set(comparable)) != 1:
            sys.exit(2)

if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, IndexError, struct.error) as error:
        print("GLB_INSPECTION_FAILED: " + str(error), file=sys.stderr)
        sys.exit(1)
