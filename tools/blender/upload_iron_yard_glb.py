#!/usr/bin/env python3
"""Upload a validated IRON YARD GLB through Roblox Open Cloud Assets API.

Default is a dry run. --upload creates a Roblox asset, but never publishes a game.
"""
import argparse
import json
import os
from pathlib import Path
import urllib.request
import urllib.error
import uuid
import time

API = "https://apis.roblox.com/assets/v1"

def env_file(path):
    out = {}
    for line in path.read_text().splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            key, value = line.split("=", 1)
            out[key.strip()] = value.strip().strip('"').strip("'")
    return out

def api_request(url, key, data=None, content_type=None):
    headers = {"x-api-key": key}
    if content_type:
        headers["Content-Type"] = content_type
    req = urllib.request.Request(url, data=data, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=90) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        body = error.read(2048).decode("utf-8", "replace")
        raise RuntimeError(f"Roblox HTTP {error.code}: {body}") from None

def multipart(fields, filename, content):
    boundary = "iron-yard-" + uuid.uuid4().hex
    b = boundary.encode()
    chunks = []
    for name, value in fields.items():
        chunks.extend([b"--" + b + b"\r\n", f'Content-Disposition: form-data; name="{name}"\r\n\r\n'.encode(), value.encode(), b"\r\n"])
    chunks.extend([b"--" + b + b"\r\n", f'Content-Disposition: form-data; name="fileContent"; filename="{filename}"\r\nContent-Type: model/gltf-binary\r\n\r\n'.encode(), content, b"\r\n", b"--" + b + b"--\r\n"])
    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--env-file", type=Path, default=Path("/etc/iron-yard/roblox.env"))
    parser.add_argument("--package", type=Path, default=Path("/tmp/iron-yard-final-assets"))
    parser.add_argument("--upload", action="store_true", help="Create an asset on Roblox; no game publication")
    args = parser.parse_args()
    settings = env_file(args.env_file)
    key = settings.get("ROBLOX_OPEN_CLOUD_API_KEY", "")
    creator_id = settings.get("ROBLOX_CREATOR_ID", "")
    creator_type = settings.get("ROBLOX_CREATOR_TYPE", "")
    glb = args.package / "iy_industrial_cover_a.glb"
    if not glb.is_file() or glb.stat().st_size < 12:
        parser.error(f"Missing GLB: {glb}")
    if glb.open("rb").read(4) != b"glTF":
        parser.error("Invalid GLB magic")
    if not creator_id.isdecimal() or creator_type not in ("user", "group"):
        parser.error("Missing or invalid creator settings")
    if not key:
        parser.error("API key not configured")
    report = {"file": str(glb), "bytes": glb.stat().st_size, "creator_id": creator_id, "creator_type": creator_type, "mode": "upload" if args.upload else "dry-run", "game_published": False}
    if not args.upload:
        print(json.dumps(report, indent=2))
        return
    metadata = {
        "assetType": "Model",
        "displayName": "IRON YARD Industrial Cover A",
        "description": "Industrial arena cover prop for IRON YARD.",
        "creationContext": {"creator": {"userId" if creator_type == "user" else "groupId": creator_id}},
    }
    data, content_type = multipart({"request": json.dumps(metadata)}, glb.name, glb.read_bytes())
    operation = api_request(API + "/assets", key, data, content_type)
    report["create_response"] = operation
    operation_id = operation.get("operationId") or operation.get("path") or operation.get("name")
    if operation_id:
        operation_id = str(operation_id).split("/")[-1]
        for _ in range(12):
            if operation.get("done"):
                break
            time.sleep(5)
            operation = api_request(API + "/operations/" + operation_id, key)
        report["operation"] = operation
    print(json.dumps(report, indent=2))

if __name__ == "__main__":
    main()
