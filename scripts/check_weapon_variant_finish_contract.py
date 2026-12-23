#!/usr/bin/env python3
"""Static contract for chassis fallback native material selection."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")
def main():
    policy = read("src/shared/WeaponVariantFinish.luau")
    assert "GetService" not in policy, "WeaponVariantFinish must stay pure"
    for needle in ("Grip = true", "Stock = true", "CheekRest = true",
                   'return "SmoothPlastic"', 'return "Metal"'):
        assert needle in policy, f"WeaponVariantFinish missing {needle!r}"
    visuals = read("src/client/WeaponVisuals.luau")
    for needle in ('WaitForChild("WeaponVariantFinish")',
                   "WeaponVariantFinish.materialFor(name)",
                   "Enum.Material[WeaponVariantFinish.materialFor(name)]"):
        assert needle in visuals, f"WeaponVisuals missing {needle!r}"
    workflow = read(".github/workflows/rojo-build.yml")
    assert "./luau scripts/test_weapon_variant_finish.luau" in workflow
    assert "python3 scripts/check_weapon_variant_finish_contract.py" in workflow
    print("IRON YARD weapon variant finish contract: OK")
if __name__ == "__main__":
    main()
