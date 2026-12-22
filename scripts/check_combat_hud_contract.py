"""Static contract for the desktop arsenal strip and kill-streak badge."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition, description="combat HUD contract"):
    if not condition:
        raise AssertionError(description)


policy = read("src/shared/LoadoutBarPolicy.luau")
hud = read("src/client/HudController.luau")
medals = read("src/shared/CombatMedalPolicy.luau")
workflow = read(".github/workflows/rojo-build.yml")

for forbidden in ("game:GetService", "Instance.new", "Players", "Workspace", "RemoteEvent"):
    require(forbidden not in policy, f"LoadoutBarPolicy must stay pure: {forbidden}")
for needle in ("LoadoutBarPolicy.MAX_SLOTS = 5", "function LoadoutBarPolicy.label(",
               "function LoadoutBarPolicy.slots(", "function LoadoutBarPolicy.activeIndex("):
    require(needle in policy, f"LoadoutBarPolicy contract missing: {needle}")

require('WaitForChild("LoadoutBarPolicy")' in hud)
require('WaitForChild("CombatMedalPolicy")' in hud)
require("LoadoutBarPolicy.slots(self.WeaponConfig.Order)" in hud)
require("if UserInputService.TouchEnabled then return end" in hud,
        "Mobile must keep its existing touch weapon lane")
require("function HudController:_updateLoadoutActive(weaponId)" in hud)
require("self:_updateLoadoutActive(weaponId)" in hud)
require("self.loadoutBar.Visible = not scoped" in hud)
require('bar.Name = "ArsenalBar"' in hud)
require("RenderStepped" not in hud.split("function HudController:_buildWeaponLabel", 1)[1].split(
    "function HudController:_updateLoadoutActive", 1)[0],
        "The arsenal strip must never run per frame")

require('label.Name = "KillStreak"' in hud)
require('GetAttribute("IronYardKillStreak")' in hud)
require("CombatMedalPolicy.medal(1, streak, false, false)" in hud)
require("streak >= 3" in hud and '== "LIVE"' in hud)
require("GetAttributeChangedSignal(\"IronYardKillStreak\")" in hud)
require("self.gui.Destroying:Connect" in hud)
require("function CombatMedalPolicy.medal(" in medals)

require("./luau scripts/test_loadout_bar_policy.luau" in workflow,
        "CI must run the loadout bar policy suite")
print("IRON YARD combat HUD contract: desktop arsenal strip and streak badge OK")
