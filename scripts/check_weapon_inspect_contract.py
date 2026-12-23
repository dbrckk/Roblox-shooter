"""Static regression for the cosmetic first-person weapon inspect."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
POLICY = (ROOT / "src/shared/WeaponInspectPolicy.luau").read_text(encoding="utf-8")
VISUALS = (ROOT / "src/client/WeaponVisuals.luau").read_text(encoding="utf-8")
CLIENT = (ROOT / "src/client/init.client.luau").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github/workflows/rojo-build.yml").read_text(encoding="utf-8")

for forbidden in ("game:GetService", "Instance.new", "Workspace", "Players", "CFrame"):
    assert forbidden not in POLICY, f"WeaponInspectPolicy must stay pure: {forbidden}"
assert "WeaponInspectPolicy.DURATION" in POLICY
assert "math.clamp" in POLICY, "NaN/huge inputs must be clamped"
for event in ("FIRE", "RELOAD", "AIM", "SWAP", "SPRINT", "DEATH"):
    assert f'"{event}"' in POLICY, f"Cancel event missing: {event}"

assert 'WaitForChild("WeaponInspectPolicy")' in VISUALS
assert "function WeaponVisuals:inspect()" in VISUALS
assert "function WeaponVisuals:cancelInspect()" in VISUALS
assert "function WeaponVisuals:_inspectMotion(now)" in VISUALS
assert "WeaponInspectPolicy.canStart({" in VISUALS
assert "self.inspectActive = false" in VISUALS
# The envelope is blended into the one existing pose pipeline, never a new loop.
assert "* equipMotion * inspectMotion" in VISUALS
assert "RenderStepped" not in VISUALS.split("function WeaponVisuals:_inspectMotion", 1)[1].split("end", 2)[0]
# Every authoritative action clears the flourish.
assert "if isScoped then self.inspectActive = false end" in VISUALS
assert "if nowReloading then self.inspectActive = false end" in VISUALS
assert "if isSprinting then self.inspectActive = false end" in VISUALS
kick = VISUALS.split("function WeaponVisuals:kick", 1)[1].split("\nfunction ", 1)[0]
assert "self.inspectActive = false" in kick
set_weapon = VISUALS.split("function WeaponVisuals:setWeapon", 1)[1].split("function WeaponVisuals:", 1)[0]
assert "self.inspectActive = false" in set_weapon, "Weapon swap must clear inspect"

# F only reaches the visual layer after menus/combat locks are already handled.
import re
f_match = re.search(r"Enum\.KeyCode\.F\b", CLIENT)
assert f_match is not None, "Inspect key binding missing"
f_index = f_match.start()
guarded = CLIENT.rindex("if combatInputBlocked() then return end", 0, f_index)
assert guarded > 0, "Inspect must sit behind the combat input guard"
assert "visuals:inspect()" in CLIENT[f_index:f_index + 220], "F must call inspect"
assert "visuals:inspect()" in CLIENT
assert "visuals:cancelInspect()" in CLIENT
menu_block = CLIENT.index("GuiService.MenuOpened:Connect(function()")
assert CLIENT.index("clearHeldCombatInput()", menu_block) > menu_block

# Cosmetic only: no shot, damage, ammo or server mutation from the inspect path.
inspect_block = VISUALS.split("function WeaponVisuals:inspect()", 1)[1].split("\nend", 1)[0]
for forbidden in ("fireWeapon", "TakeDamage", "ammo", "RemoteEvent"):
    assert forbidden not in inspect_block, f"Inspect must not touch {forbidden}"

assert "./luau scripts/test_weapon_inspect_policy.luau" in WORKFLOW
print("IRON YARD weapon inspect contract: pure envelope, cancellation and idle-only input OK")
