#!/usr/bin/env python3
"""Configure the Roblox creator identity without printing or changing the API key."""
from pathlib import Path
import os

ENV_PATH = Path("/etc/iron-yard/roblox.env")
CREATOR_ID = "9774173158"
CREATOR_TYPE = "user"

def main():
    if not ENV_PATH.is_file():
        raise SystemExit("Missing /etc/iron-yard/roblox.env; configure credentials first")
    lines = ENV_PATH.read_text().splitlines()
    if not any(line.startswith("ROBLOX_OPEN_CLOUD_API_KEY=") and line.split("=", 1)[1] for line in lines):
        raise SystemExit("Missing ROBLOX_OPEN_CLOUD_API_KEY")
    lines = [line for line in lines if not line.startswith(("ROBLOX_CREATOR_ID=", "ROBLOX_CREATOR_TYPE="))]
    lines.extend((f"ROBLOX_CREATOR_ID={CREATOR_ID}", f"ROBLOX_CREATOR_TYPE={CREATOR_TYPE}"))
    temp = ENV_PATH.with_name(ENV_PATH.name + ".tmp")
    fd = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(fd, "w") as stream:
            stream.write("\n".join(lines) + "\n")
        os.replace(temp, ENV_PATH)
        os.chmod(ENV_PATH, 0o600)
    finally:
        if temp.exists():
            temp.unlink()
    print(f"Configured Roblox creator: {CREATOR_TYPE}/{CREATOR_ID}")
    print("API key preserved; no upload attempted.")

if __name__ == "__main__":
    main()
