#!/usr/bin/env python3
"""Offline asset pipeline smoke check for IRON YARD.

Invokes Blender to generate the asset in a temporary directory, validates the GLB,
and stages the Studio import package. No Roblox network calls or publication.
"""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]

def run(args, timeout):
    result = subprocess.run(args, cwd=ROOT, timeout=timeout, check=True,
                            text=True, capture_output=True)
    return result.stdout[-3000:]

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--blender", default="blender")
    parser.add_argument("--keep-output", type=Path)
    args = parser.parse_args()
    blender = shutil.which(args.blender)
    if not blender:
        parser.error("Blender executable not found")
    with tempfile.TemporaryDirectory(prefix="iy-asset-") as tmp:
        root = Path(tmp)
        generated = root / "generated"
        staged = root / "studio"
        logs = []
        logs.append(run([blender, "-b", "--factory-startup", "--python",
                         str(ROOT / "tools/blender/generate_cover.py"), "--",
                         "--output-dir", str(generated)], 120))
        logs.append(run([sys.executable, str(ROOT / "tools/blender/validate_glb.py"),
                         str(generated)], 30))
        logs.append(run([sys.executable, str(ROOT / "tools/blender/prepare_roblox_import.py"),
                         "--source", str(generated), "--destination", str(staged)], 30))
        manifest = json.loads((staged / "iy_industrial_cover_a.manifest.json").read_text())
        if args.keep_output:
            target = args.keep_output.resolve()
            if target.exists() and any(target.iterdir()):
                parser.error("--keep-output must be an empty or nonexistent directory")
            target.mkdir(parents=True, exist_ok=True)
            for item in staged.iterdir():
                shutil.copy2(item, target / item.name)
        print(json.dumps({"pipeline": "pass", "asset": manifest["asset_name"],
                          "sha256": manifest["sha256"],
                          "triangles": manifest["triangles"],
                          "studio_package": str(args.keep_output.resolve()) if args.keep_output else "temporary",
                          "published": False}, sort_keys=True))

if __name__ == "__main__":
    try:
        main()
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
        print("PIPELINE_FAILED: " + str(exc), file=sys.stderr)
        if isinstance(exc, subprocess.CalledProcessError):
            print((exc.stderr or "")[-2000:], file=sys.stderr)
        sys.exit(1)
