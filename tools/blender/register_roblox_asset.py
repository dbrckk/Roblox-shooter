#!/usr/bin/env python3
"""Safely record a reviewed Roblox mesh asset ID after Studio import.

Never uploads or publishes. Writes a separate registry file atomically and refuses
to overwrite a different ID. Usage:
 python3 tools/blender/register_roblox_asset.py --manifest /tmp/iron-yard-assets/iy_industrial_cover_a.manifest.json --asset-id 123456789 --registry /tmp/iron-yard-registry.json
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import tempfile

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--manifest", type=Path, required=True)
    p.add_argument("--asset-id", required=True)
    p.add_argument("--registry", type=Path, required=True)
    a = p.parse_args()
    if not a.asset_id.isascii() or not a.asset_id.isdecimal() or int(a.asset_id) <= 0:
        p.error("asset-id must be a positive numeric Roblox asset ID")
    manifest = json.loads(a.manifest.read_text(encoding="utf-8"))
    name = manifest["asset_name"]
    if name != "iy_industrial_cover_a" or manifest["status"] != "generated_not_uploaded":
        p.error("unapproved manifest")
    glb = a.manifest.parent / manifest["file"]
    if hashlib.sha256(glb.read_bytes()).hexdigest() != manifest["sha256"]:
        p.error("GLB digest mismatch")
    registry = json.loads(a.registry.read_text(encoding="utf-8")) if a.registry.exists() else {"schema_version": 1, "assets": {}}
    if registry.get("schema_version") != 1 or not isinstance(registry.get("assets"), dict):
        p.error("unsupported registry")
    previous = registry["assets"].get(name)
    record = {"roblox_asset_id": int(a.asset_id), "sha256": manifest["sha256"],
              "source": manifest["source"], "review_status": "studio_imported_review_pending"}
    if previous and previous != record:
        p.error("registry conflict: refusing to replace existing ID or digest")
    registry["assets"][name] = record
    a.registry.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".registry-", dir=str(a.registry.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as file:
            json.dump(registry, file, indent=2, sort_keys=True)
            file.write("\n")
            file.flush()
            os.fsync(file.fileno())
        os.replace(temporary, a.registry)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    print(json.dumps({"registered": True, "asset": name, "asset_id": int(a.asset_id),
                      "status": record["review_status"], "published": False}))

if __name__ == "__main__":
    main()
