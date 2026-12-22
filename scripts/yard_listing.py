"""Update only the description of the existing public IRON YARD root place."""
import json
import os
from pathlib import Path
import urllib.error
import urllib.request

from publish_public_roblox import API_HOST, verify_target, request

UNIVERSE = "10775909016"
PLACE = "99189039770065"
URL = f"{API_HOST}/cloud/v2/universes/{UNIVERSE}/places/{PLACE}"


def main():
    key = os.environ["ROBLOX_OPEN_CLOUD_API_KEY"]
    verify_target(UNIVERSE, PLACE, key)
    description = Path("marketing/description.txt").read_text().strip()
    if not 50 <= len(description) <= 1000:
        raise SystemExit("Unexpected description length")
    before = request("GET", URL, key)
    if before.get("description") == description:
        print("Description already matches")
        return
    if before.get("description"):
        raise SystemExit("Existing description changed, review before replacing")
    patch = urllib.request.Request(
        URL + "?updateMask=description", method="PATCH",
        headers={"x-api-key": key, "Content-Type": "application/json"},
        data=json.dumps({"description": description}).encode())
    try:
        with urllib.request.urlopen(patch, timeout=60) as response:
            print("Description PATCH", response.status)
    except urllib.error.HTTPError as error:
        raise SystemExit(f"Roblox description PATCH HTTP {error.code}") from None
    if request("GET", URL, key).get("description") != description:
        raise SystemExit("Read-back did not match")
    print("Description verified")


if __name__ == "__main__":
    main()
