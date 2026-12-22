"""Static contract for the duel versus intro."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition, description="duel intro contract"):
    if not condition:
        raise AssertionError(description)


policy = read("src/shared/DuelIntroPolicy.luau")
client = read("src/client/DuelIntro.client.luau")
workflow = read(".github/workflows/rojo-build.yml")

for forbidden in ("game:GetService", "Instance.new", "Players", "Workspace", "RemoteEvent"):
    require(forbidden not in policy, f"DuelIntroPolicy must stay pure: {forbidden}")
for needle in ("DuelIntroPolicy.DURATION = 1.8",
               "function DuelIntroPolicy.shouldShow(",
               "function DuelIntroPolicy.teamLabel(",
               "function DuelIntroPolicy.scoreLabel(",
               "function DuelIntroPolicy.matchPoint(",
               "function DuelIntroPolicy.subtitle(",
               'phase ~= "DUEL_PREP" or mode ~= "DUEL"'):
    require(needle in policy, f"DuelIntroPolicy contract missing: {needle}")

require('WaitForChild("DuelIntroPolicy")' in client)
require("DuelIntroPolicy.shouldShow(phase, mode, practice, menuOpen, aId, bId, bout)" in client)
require('GetAttribute("IronYardDuelPlayerA")' in client)
require('GetAttribute("IronYardDuelPlayerB")' in client)
require('GetAttribute("IronYardDuelScoreA")' in client)
require('GetAttribute("IronYardDuelScoreB")' in client)
require("DuelIntroPolicy.DURATION" in client)
require("GuiService.ReducedMotionEnabled" in client)
require('GetAttribute("IronYardSettingsOpen")' in client)
require("PracticeMode.active(player)" in client)
require("GuiService.MenuOpened" in client and "GuiService.MenuClosed" in client)
require("gui.DisplayOrder = 29" in client,
        "The intro must stay below the results card (30)")
require("script.Destroying" in client and "gui:Destroy()" in client)
require("cancelTweens()" in client)
require("FireServer" not in client and "SetAttribute" not in client,
        "The intro must never write or send state")
require("RenderStepped" not in client and "BindToRenderStep" not in client)

require("./luau scripts/test_duel_intro_policy.luau" in workflow,
        "CI must run the duel intro policy suite")
print("IRON YARD duel intro contract: prep-only versus card and safe cleanup OK")
