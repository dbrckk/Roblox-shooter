"""Read-only verification of the approved IRON YARD promotional artwork."""
import json
import os
import urllib.request
from pathlib import Path
from publish_public_roblox import API_HOST, verify_target, request
from yard_listing import PLACE, UNIVERSE, URL

ICON = "assets/121334650318894"
COVER = "assets/114099955947985"


def main():
    key = os.environ["ROBLOX_OPEN_CLOUD_API_KEY"]
    verify_target(UNIVERSE, PLACE, key)
    description = Path("marketing/description.txt").read_text().strip()
    print("Description matches", request("GET", URL, key).get("description") == description)
    assets = os.environ["ROBLOX_OPEN_CLOUD_ASSETS_KEY"]
    for path in (ICON, COVER, "assets/" + PLACE):
        info = request("GET", API_HOST + "/assets/v1/" + path, assets)
        print(path, info.get("moderationResult"), info.get("icon"), info.get("previews"))
    # Place asset GET omits the icon and previews. Check the public endpoints
    # without forwarding either API key.
    def public(url):
        with urllib.request.urlopen(url, timeout=30) as response:
            return json.load(response)["data"]

    media = public(f"https://games.roblox.com/v2/games/{UNIVERSE}/media")
    if not any(f"assets/{item.get('imageId')}" == COVER and item.get("approved") for item in media):
        raise SystemExit("Gallery approval pending")
    base = "https://thumbnails.roblox.com/v1/"
    icon = public(base + f"games/icons?universeIds={UNIVERSE}&size=512x512&format=Png")[0]
    asset = public(base + f"assets?assetIds={ICON.split('/')[-1]}&size=512x512&format=Png")[0]
    if icon["state"] != "Completed" or asset["state"] != "Completed":
        raise SystemExit("Icon rendering pending")
    if icon["imageUrl"].split("/")[3] != asset["imageUrl"].split("/")[3]:
        raise SystemExit("Icon mismatch")
    print("Public icon and approved gallery image verified")


if __name__ == "__main__":
    main()
