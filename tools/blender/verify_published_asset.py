#!/usr/bin/env python3
"""Read-only Roblox Open Cloud verification for IRON YARD Blender asset."""
import argparse
import hashlib
import json
from pathlib import Path
import urllib.error
import urllib.request

ASSET_ID = "83859410103335"
SHA256 = "a2f5ca1599da05f8375b7347f9ba61eca9a5d0fcfb8eb63b0cc46c1610c13f86"

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--env-file", type=Path, default=Path("/etc/iron-yard/roblox.env"))
    parser.add_argument("--glb", type=Path, default=Path("/tmp/iron-yard-final-assets/iy_industrial_cover_a.glb"))
    args = parser.parse_args()
    settings = {}
    for line in args.env_file.read_text().splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            key, value = line.split("=", 1)
            settings[key.strip()] = value.strip().strip('"').strip("'")
    if not args.glb.is_file():
        parser.error("GLB file missing")
    digest = hashlib.sha256(args.glb.read_bytes()).hexdigest()
    report = {"asset_id": ASSET_ID, "glb_sha256_matches": digest == SHA256, "asset_api_checked": False}
    if digest != SHA256:
        print(json.dumps(report, indent=2))
        raise SystemExit(2)
    api_key = settings.get("ROBLOX_OPEN_CLOUD_API_KEY")
    if not api_key:
        parser.error("Roblox API key missing")
    request = urllib.request.Request(
        "https://apis.roblox.com/assets/v1/assets/" + ASSET_ID,
        headers={"x-api-key": api_key},
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            data = json.load(response)
            report.update({"asset_api_checked": True, "http_status": response.status,
                           "asset_type": data.get("assetType"), "state": data.get("state"),
                           "is_published": data.get("isPublished"),
                           "moderation_state": data.get("moderationResult", {}).get("moderationState"),
                           "creator": data.get("creationContext", {}).get("creator", {})})
    except urllib.error.HTTPError as error:
        report.update({"http_status": error.code, "asset_api_checked": True,
                       "note": "Asset read permission may be absent; no write attempted"})
    except urllib.error.URLError:
        report["network_error"] = True
    print(json.dumps(report, indent=2))
    if report.get("http_status") != 200:
        raise SystemExit(1)

if __name__ == "__main__":
    main()
