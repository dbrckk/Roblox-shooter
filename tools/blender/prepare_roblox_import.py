#!/usr/bin/env python3
"""Stage a verified GLB for manual Roblox Studio 3D Importer review.

Does not upload assets, modify Roblox experiences, or read credentials.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import sys

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True)
    parser.add_argument("--destination", required=True)
    args = parser.parse_args()
    source = Path(args.source).resolve()
    destination = Path(args.destination).resolve()
    manifest = json.loads((source / "iy_industrial_cover_a.manifest.json").read_text())
    name = manifest.get("file")
    if name != "iy_industrial_cover_a.glb":
        raise ValueError("unapproved filename")
    glb = source / name
    data = glb.read_bytes()
    if hashlib.sha256(data).hexdigest() != manifest.get("sha256"):
        raise ValueError("SHA-256 mismatch")
    if len(data) != manifest.get("size_bytes"):
        raise ValueError("size mismatch")
    if manifest.get("status") != "generated_not_uploaded" or manifest.get("roblox_asset_id") is not None:
        raise ValueError("unexpected import state")
    if manifest.get("triangles", 999999) > 5000:
        raise ValueError("mobile triangle budget exceeded")
    destination.mkdir(parents=True, exist_ok=True)
    if destination == source:
        raise ValueError("destination must differ from source")
    shutil.copyfile(glb, destination / name)
    shutil.copyfile(source / "iy_industrial_cover_a.manifest.json",
                    destination / "iy_industrial_cover_a.manifest.json")
    instructions = """IRON YARD / ROBLOX STUDIO IMPORT REVIEW
1. Open a local, unpublished copy of the IRON YARD experience in Roblox Studio.
2. Use Studio's 3D Importer to import iy_industrial_cover_a.glb.
3. Inspect size, orientation, pivot, face normals, materials and mesh grouping.
4. Add a simple anchored box collision proxy (3 x 0.65 x 1.29 studs if the import is scaled to those dimensions). Verify actual Studio units and placement.
5. Check sightlines and cover height, and test on Android/mobile graphics quality.
6. Confirm ownership and record the real mesh asset ID only after successful upload.
7. Do not publish the experience until reviewed and explicitly authorized.
"""
    (destination / "IMPORT_REVIEW.txt").write_text(instructions, encoding="utf-8")
    print(json.dumps({"ready_for_studio_review": True,
                      "path": str(destination),
                      "sha256": manifest["sha256"],
                      "published": False}))

if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as exc:
        print("IMPORT_PREPARATION_FAILED: " + str(exc), file=sys.stderr)
        sys.exit(1)
