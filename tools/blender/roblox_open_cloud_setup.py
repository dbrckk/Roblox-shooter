#!/usr/bin/env python3
"""Check Roblox Open Cloud credentials without displaying or uploading a secret."""
import argparse
import json
import os
from pathlib import Path
import urllib.request
import urllib.error

def read_env(path):
    if not path.is_file():
        return {}
    values = {}
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip().strip('"').strip("'")
    return values

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--env-file", type=Path, default=Path("/etc/iron-yard/roblox.env"))
    parser.add_argument("--check-network", action="store_true", help="Test authenticated read-only Roblox endpoint")
    args = parser.parse_args()
    values = read_env(args.env_file)
    key = os.environ.get("ROBLOX_OPEN_CLOUD_API_KEY") or values.get("ROBLOX_OPEN_CLOUD_API_KEY") or ""
    creator_id = os.environ.get("ROBLOX_CREATOR_ID") or values.get("ROBLOX_CREATOR_ID") or ""
    creator_type = os.environ.get("ROBLOX_CREATOR_TYPE") or values.get("ROBLOX_CREATOR_TYPE") or ""
    report = {
        "credential_present": bool(key),
        "creator_id_present": bool(creator_id),
        "creator_type": creator_type if creator_type in ("user", "group") else "missing_or_invalid",
        "asset_upload_attempted": False,
        "public_game_modified": False,
    }
    if args.check_network and key and creator_type == "user" and creator_id.isdecimal():
        # Read-only user info endpoint checks authentication, NOT asset-upload permissions.
        req = urllib.request.Request(f"https://apis.roblox.com/cloud/v2/users/{creator_id}", headers={"x-api-key": key})
        try:
            with urllib.request.urlopen(req, timeout=15) as response:
                report["read_only_http_status"] = response.status
        except urllib.error.HTTPError as error:
            report["read_only_http_status"] = error.code
        except urllib.error.URLError:
            report["read_only_network_error"] = True
        report["asset_write_permissions_verified"] = False
    elif args.check_network:
        report["read_only_check_skipped"] = "numeric user creator ID required"
        report["asset_write_permissions_verified"] = False
    print(json.dumps(report, indent=2))
    if not key:
        raise SystemExit(2)

if __name__ == "__main__":
    main()
