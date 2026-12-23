#!/usr/bin/env python3
"""Static contract for polymer/soft surface VFX and traversal audio coverage."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")
def main():
    profile = read("src/shared/CombatVfxProfile.luau")
    for needle in ('Plastic = "POLYMER"', 'SmoothPlastic = "POLYMER"',
                   'Fabric = "SOFT"', 'Leather = "SOFT"',
                   'Neon = "GLASS"', 'Ice = "GLASS"',
                   "POLYMER = {", "SOFT = {", "dust = false",
                   "POLYMER = { gravity = 0.46", "SOFT = { gravity = 0.32"):
        assert needle in profile, f"CombatVfxProfile missing {needle!r}"
    visuals = read("src/client/WeaponVisuals.luau")
    assert "and surface.dust ~= false then" in visuals, "impact dust must respect surface.dust"
    contact = read("src/client/MovementContactAudio.luau")
    for needle in ("POLYMER = { id =", "SOFT = { id ="):
        assert needle in contact, f"MovementContactAudio missing {needle!r}"
    movement = read("src/client/MovementAudio.luau")
    for needle in ("POLYMER = { id =", "SOFT = { id ="):
        assert needle in movement, f"MovementAudio missing {needle!r}"
    workflow = read(".github/workflows/rojo-build.yml")
    assert "python3 scripts/check_surface_vfx_contract.py" in workflow
    assert "./luau scripts/test_combat_vfx_profile.luau" in workflow
    print("IRON YARD surface VFX contract: OK")
if __name__ == "__main__":
    main()
