"""Static contract for the local elimination camera."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition, description="killcam contract"):
    if not condition:
        raise AssertionError(description)


policy = read("src/shared/KillcamPolicy.luau")
client = read("src/client/Killcam.client.luau")
notice = read("src/server/DeathNotice.luau")
weapon = read("src/server/WeaponService.luau")
bots = read("src/server/BotService.luau")
workflow = read(".github/workflows/rojo-build.yml")

for forbidden in ("game:GetService", "Instance.new", "Workspace", "Players",
                  "CFrame", "Vector3", "RemoteEvent"):
    require(forbidden not in policy, f"KillcamPolicy must stay pure: {forbidden}")
for needle in ("KillcamPolicy.DURATION = 1.6", "function KillcamPolicy.shouldPlay(",
               "function KillcamPolicy.shot(", "function KillcamPolicy.blend(",
               "function KillcamPolicy.point(", "KillcamPolicy.MAX_DISTANCE = 300"):
    require(needle in policy, f"KillcamPolicy contract missing: {needle}")

# Server: one validated snapshot, written on the victim character only.
require('SetAttribute("IronYardDefeatPosition", position)' in notice)
require("local function validPosition(value)" in notice)
require("typeof(value) ~= \"Vector3\"" in notice)
require("math.abs(x) == math.huge" in notice)
require("value.Magnitude > 100000" in notice)
require(weapon.count("DeathNotice.record(") == 2)
require(weapon.count("HumanoidRootPart") >= 2,
        "Both firearm kill paths must publish the attacker snapshot")
require("bot.root and bot.root.Position" in bots,
        "Bot eliminations must publish the bot snapshot")

# Client: one bounded render step, restored camera, no authority.
require('WaitForChild("KillcamPolicy")' in client)
require("KillcamPolicy.shouldPlay(state)" in client)
require('child:GetAttribute("IronYardDefeatPosition")' in client
        or 'character:GetAttribute("IronYardDefeatPosition")' in client)
require("Enum.CameraType.Scriptable" in client)
require("camera.CameraType = savedCameraType" in client,
        "The original camera mode must be restored")
require("RunService:BindToRenderStep(\"IronYardKillcam\"" in client)
require("RunService:UnbindFromRenderStep(\"IronYardKillcam\")" in client)
require("Enum.RenderPriority.Camera.Value + 1" in client)
require("task.delay(KillcamPolicy.DURATION" in client)
require("GuiService.ReducedMotionEnabled" in client)
require("PracticeMode.active(player)" in client)
require('GetAttribute("IronYardSpectating")' in client)
require("CharacterAdded:Connect" in client and "stop(true)" in client)
require("script.Destroying" in client and "untrack()" in client)
require("FireServer" not in client and "SetAttribute" not in client,
        "The killcam must never write or send gameplay state")
require("RenderStepped" not in client, "Only the scoped camera render step is allowed")

require("./luau scripts/test_killcam_policy.luau" in workflow,
        "CI must run the killcam policy suite")
print("IRON YARD killcam contract: server snapshot, bounded camera and restore OK")
