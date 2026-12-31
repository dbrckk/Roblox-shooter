#!/usr/bin/env python3
"""Read-only VPS audit of IRON YARD Blender-to-Roblox integration.

This checks source wiring and asset availability; it cannot prove that Roblox
Studio or a live server successfully instantiated the model.
"""
import argparse
import json
from pathlib import Path
import subprocess
import sys

ASSET_ID = "83859410103335"
TARGET = 'COVER / movable roadblock 1'

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--verify-cloud", action="store_true")
    args = parser.parse_args()
    root = args.repo.resolve()
    bridge = root / "src/server/BlenderCoverAsset.luau"
    art = root / "src/server/CoverArt.luau"
    registry = root / "tools/blender/iron_yard_cover_a.asset.json"
    result = {"audit": "iron_yard_blender_remote", "repo": str(root)}
    checks = {}
    if bridge.is_file():
        source = bridge.read_text(encoding="utf-8")
        checks["asset_id_in_bridge"] = ASSET_ID in source
        checks["loadasset_wired"] = "InsertService:LoadAsset" in source
        checks["visual_collision_disabled"] = all(x in source for x in ("CanCollide = false", "CanTouch = false", "CanQuery = false"))
        checks["native_fallback_possible"] = "return false" in source
    else:
        checks["bridge_exists"] = False
    if art.is_file():
        source = art.read_text(encoding="utf-8")
        checks["cover_art_requires_bridge"] = "BlenderCoverAsset" in source
        checks["pilot_target_wired"] = TARGET in source
        checks["fallback_wired"] = "dress(folder, item, plan)" in source
    else:
        checks["cover_art_exists"] = False
    if registry.is_file():
        data = json.loads(registry.read_text(encoding="utf-8"))
        checks["registry_asset_matches"] = str(data.get("roblox_asset_id")) == ASSET_ID
        checks["registry_review_pending"] = data.get("review_status") == "studio_visual_collision_review_pending"
    else:
        checks["registry_exists"] = False
    result["checks"] = checks
    result["static_integration_pass"] = all(checks.values())
    result["runtime_model_loaded"] = "not_verified"
    result["runtime_visual_review"] = "not_verified"
    result["game_published_by_audit"] = False
    if args.verify_cloud:
        verifier = root / "tools/blender/verify_published_asset.py"
        proc = subprocess.run([sys.executable, str(verifier)], capture_output=True, text=True, timeout=40)
        result["cloud_verification_exit_code"] = proc.returncode
        try:
            result["cloud"] = json.loads(proc.stdout)
        except ValueError:
            result["cloud"] = {"error": "cloud_verifier_returned_no_json"}
    print(json.dumps(result, indent=2, ensure_ascii=False))
    if not result["static_integration_pass"] or (args.verify_cloud and result["cloud_verification_exit_code"] != 0):
        sys.exit(1)

if __name__ == "__main__":
    main()
