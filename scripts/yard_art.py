"""Publish the two approved IRON YARD images. Never replace place content."""
import hashlib
import json
import os
import re
import time
import urllib.error
import urllib.request
from pathlib import Path
from publish_public_roblox import API_HOST, verify_target
from yard_listing import PLACE, UNIVERSE

FILES = {
    "icon.png": "adde7d7d6a2408ec9952f5d7018f1781f41597a37d33605e04304000aa83b5c2",
    "cover.jpg": "7541f51b4153b27dc959c440ddc9f71daebde431b0d3b3bd522e6e1a9478bfa5",
}


def api(path, method="GET", metadata=None, filename=None):
    headers = {"x-api-key": os.environ["ROBLOX_OPEN_CLOUD_ASSETS_KEY"]}
    data = None
    if metadata:
        boundary = "YardPublicArt2026"
        headers["Content-Type"] = "multipart/form-data; boundary=" + boundary
        data = (f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n'
                f'Content-Type: application/json\r\n\r\n{json.dumps(metadata)}\r\n').encode()
        if filename:
            image = Path("marketing", filename).read_bytes()
            if hashlib.sha256(image).hexdigest() != FILES[filename]:
                raise SystemExit("Unapproved image")
            mime = "image/png" if filename.endswith(".png") else "image/jpeg"
            data += (f'--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; '
                     f'filename="{filename}"\r\nContent-Type: {mime}\r\n\r\n').encode()
            data += image + b"\r\n"
        data += f'--{boundary}--\r\n'.encode()
    req = urllib.request.Request(API_HOST + "/assets/v1/" + path, data, headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=60) as res:
            return json.load(res)
    except urllib.error.HTTPError as err:
        msg = err.read().decode(errors="replace").replace(headers["x-api-key"], "***")
        raise SystemExit(f"{method} {path} HTTP {err.code} {msg[:420]!r}") from None


def upload(filename, title):
    op = api("assets", "POST", {
        "assetType": "Image", "displayName": "IRON YARD " + title,
        "description": "Original promotional artwork for IRON YARD.",
        "creationContext": {"creator": {"userId": "9774173158"},
                            "assetPrivacy": "OpenUse", "expectedPrice": 0}
    }, filename)
    path = op["path"]
    if not re.fullmatch(r"operations/[\w-]+", path):
        raise SystemExit("Unexpected operation path")
    print(filename, path, flush=True)
    for _ in range(45):
        if op.get("done"):
            if op.get("error"):
                raise SystemExit(str(op["error"])[:250])
            asset = "assets/" + str(int(op["response"]["assetId"]))
            print(filename, asset, flush=True)
            return asset
        time.sleep(2)
        op = api(path)
    raise SystemExit("Upload still processing")


def main():
    verify_target(UNIVERSE, PLACE, os.environ["ROBLOX_OPEN_CLOUD_API_KEY"])
    target = "assets/" + PLACE
    before = api(target)
    print("Current art", before.get("icon"), before.get("previews"))
    if before.get("previews"):
        raise SystemExit("Existing previews found. Preserve them.")
    icon = upload("icon.png", "Operator")
    cover = upload("cover.jpg", "Freight Yard")
    art = {"assetType": "Place", "assetId": PLACE, "icon": icon,
           "previews": [{"asset": cover, "altText": "Deux joueurs entre les conteneurs du terminal IRON YARD"}]}
    api(target + "?updateMask=icon%2Cpreviews", "PATCH", art)
    after = api(target)
    print("Saved art", after.get("icon"), after.get("previews"))
    if after.get("icon") != icon or not any(p.get("asset") == cover for p in after.get("previews", [])):
        raise SystemExit("Art read-back pending")


if __name__ == "__main__":
    main()
