"""Read-only verification of the approved IRON YARD promotional artwork."""
import os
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
    if info.get("icon") != ICON or not any(p.get("asset") == COVER for p in info.get("previews") or []):
        raise SystemExit("Art read-back pending")


if __name__ == "__main__":
    main()
