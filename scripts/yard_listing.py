"""Update only the description of the existing public IRON YARD root place."""
import json
import os
import time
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
        assets = os.environ.get("ROBLOX_OPEN_CLOUD_ASSETS_KEY")
        if error.code != 403 or not assets:
            raise SystemExit(f"Roblox description PATCH HTTP {error.code}") from None
        print("Place metadata unavailable with publishing key. Using Assets API.")
        boundary = "YardMetadataOnly"
        payload = json.dumps({"assetType":"Place", "assetId":PLACE, "description":description})
        body = (f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n'
                f'Content-Type: application/json\r\n\r\n{payload}\r\n--{boundary}--\r\n')
        update = urllib.request.Request(
            f"{API_HOST}/assets/v1/assets/{PLACE}?updateMask=description", method="PATCH",
            headers={"x-api-key":assets,"Content-Type":f"multipart/form-data; boundary={boundary}"},
            data=body.encode())
        try:
            with urllib.request.urlopen(update, timeout=60) as result:
                print("Assets metadata PATCH",result.status)
        except urllib.error.HTTPError as failure:
            raise SystemExit(f"Roblox Assets PATCH HTTP {failure.code}") from None
    for _ in range(5):
        if request("GET", URL, key).get("description") == description:
            break
        time.sleep(2)
    if request("GET", URL, key).get("description") != description:
        raise SystemExit("Read-back did not match")
    print("Description verified")


if __name__ == "__main__":
    main()
