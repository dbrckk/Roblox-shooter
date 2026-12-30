#!/usr/bin/env python3
"""Offline verification of generated IRON YARD GLB and manifest; no dependencies."""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys

def validate(directory):
    root = Path(directory).resolve()
    manifest = root / "iy_industrial_cover_a.manifest.json"
    data = json.loads(manifest.read_text(encoding="utf-8"))
    filename = data.get("file")
    if filename != "iy_industrial_cover_a.glb":
        raise ValueError("unexpected filename")
    glb = root / filename
    raw = glb.read_bytes()
    if len(raw) != data["size_bytes"]:
        raise ValueError("file size mismatch")
    if hashlib.sha256(raw).hexdigest() != data["sha256"]:
        raise ValueError("sha256 mismatch")
    if len(raw) < 20:
        raise ValueError("truncated GLB")
    magic, version, length = struct.unpack_from("<4sII", raw)
    if magic != b"glTF" or version != 2 or length != len(raw):
        raise ValueError("invalid GLB header")
    offset = 12
    chunk_len, chunk_type = struct.unpack_from("<I4s", raw, offset)
    offset += 8
    if chunk_type != b"JSON" or offset + chunk_len > len(raw):
        raise ValueError("missing JSON chunk")
    gltf = json.loads(raw[offset:offset + chunk_len])
    if not gltf.get("meshes") or not gltf.get("materials"):
        raise ValueError("missing geometry or materials")
    if data["status"] != "generated_not_uploaded" or data["roblox_asset_id"] is not None:
        raise ValueError("unexpected publication status")
    if data["triangles"] > 5000:
        raise ValueError("mobile triangle budget exceeded")
    print(json.dumps({"valid": True, "file": filename, "bytes": len(raw),
                      "meshes": len(gltf["meshes"]), "materials": len(gltf["materials"]),
                      "triangles_reported": data["triangles"], "sha256": data["sha256"]}))

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("directory")
    args = p.parse_args()
    try:
        validate(args.directory)
    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as exc:
        print("ASSET_VALIDATION_FAILED: " + str(exc), file=sys.stderr)
        sys.exit(1)
