#!/usr/bin/env python3
"""Offline Roblox Studio import preflight. Never uploads, publishes or reads API keys."""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--package", type=Path, required=True)
    args = parser.parse_args()
    root = args.package.resolve()
    manifest_path = root / "iy_industrial_cover_a.manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("file") != "iy_industrial_cover_a.glb":
        raise ValueError("unexpected filename")
    glb = root / manifest["file"]
    raw = glb.read_bytes()
    if hashlib.sha256(raw).hexdigest() != manifest.get("sha256"):
        raise ValueError("digest mismatch")
    if len(raw) != manifest.get("size_bytes"):
        raise ValueError("size mismatch")
    if len(raw) < 20 or struct.unpack_from("<4sII", raw) != (b"glTF", 2, len(raw)):
        raise ValueError("invalid GLB header")
    if manifest.get("status") != "generated_not_uploaded":
        raise ValueError("unexpected publication status")
    if manifest.get("roblox_asset_id") is not None:
        raise ValueError("asset already has an ID")
    if manifest.get("triangles", 100000) > 5000:
        raise ValueError("triangle budget exceeded")
    if not (root / "IMPORT_REVIEW.txt").is_file():
        raise ValueError("missing Studio import checklist")
    result = {
        "offline_preflight": "pass",
        "file": str(glb),
        "bytes": len(raw),
        "sha256": manifest["sha256"],
        "triangles_reported": manifest["triangles"],
        "next": "Import GLB using Roblox Studio 3D Importer in an unpublished local copy; review materials, scaling, collisions and ownership.",
        "roblox_asset_id": None,
        "uploaded": False,
        "published": False,
    }
    print(json.dumps(result, indent=2))

if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as error:
        print("ROBLOX_IMPORT_PREFLIGHT_FAILED: " + str(error), file=sys.stderr)
        sys.exit(1)
