"""Static contract for the end-of-match FFA podium.

The pure policy proves the data matrix. This contract proves the wiring: the
client reads only the frozen server snapshot, the results card waits for the
podium, and no score, remote or gameplay rule is touched.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition, description="podium contract"):
    if not condition:
        raise AssertionError(description)


policy = read("src/shared/PodiumPolicy.luau")
client = read("src/client/Podium.client.luau")
results = read("src/client/RoundResults.client.luau")
workflow = read(".github/workflows/rojo-build.yml")
test = read("scripts/test_podium_policy.luau")

# 1. Pure policy: no engine API, no score authority.
for forbidden in ("game:GetService", "Instance.new", "TweenService", "Workspace",
                  "Players", "RemoteEvent"):
    require(forbidden not in policy, f"PodiumPolicy must stay pure: {forbidden}")
for needle in ("PodiumPolicy.MAX_ENTRIES = 3",
               "PodiumPolicy.DURATION = 3.4",
               "function PodiumPolicy.shouldShow(",
               "function PodiumPolicy.entries(",
               "math.abs(value) ~= math.huge"):
    require(needle in policy, f"PodiumPolicy contract missing: {needle}")
require('matchMode ~= "DUEL"' in policy, "Duels must keep their own results card")
require('phase == "RESULTS"' in policy, "The podium is a RESULTS-only screen")

# 2. Client reads the frozen server snapshot and never writes authoritative data.
require('WaitForChild("PodiumPolicy")' in client)
require('Workspace:GetAttribute("IronYardFinalStandings")' in client)
require("PodiumPolicy.entries(decoded, player.UserId)" in client)
require("PodiumPolicy.shouldShow(phase, practice, mode, #entries)" in client)
require("HttpService.JSONDecode" in client)
require("PodiumPolicy.DURATION" in client)
require("GuiService.ReducedMotionEnabled" in client)
require("FireServer" not in client and "FireAllClients" not in client,
        "The podium must never create or use a remote")
require("SetAttribute" in client and "playerGui:SetAttribute" in client)
require('Workspace:SetAttribute' not in client,
        "The podium may only toggle its local PlayerGui presentation flag")
require("RenderStepped" not in client and "BindToRenderStep" not in client,
        "No per-frame work is allowed")
require("script.Destroying" in client and "gui:Destroy()" in client)
require('playerGui:SetAttribute("IronYardPodiumActive", false)' in client,
        "Every exit path must release the results card")
require("gui.DisplayOrder = 30" in client,
        "The podium shares the results lane; the card is hidden while it plays")

# 3. The results card explicitly waits for the podium and then reappears.
require('playerGui:GetAttribute("IronYardPodiumActive") == true' in results,
        "RoundResults must not draw under an active podium")
require('playerGui:GetAttributeChangedSignal("IronYardPodiumActive"):Connect(render)'
        in results, "RoundResults must refresh when the podium releases the lane")

# 4. Executable suite and CI wiring.
for needle in ("Policy.shouldShow(", "Policy.entries(", "Policy.MAX_ENTRIES",
               "Policy.DURATION", "0 / 0", "1 / 0", "tied first place",
               "A bot never owns the podium", "2v2 teammate"):
    require(needle.lower() in test.lower(), f"Podium Luau suite missing: {needle}")
require("./luau scripts/test_podium_policy.luau" in workflow,
        "CI must run the podium policy suite")

print("IRON YARD podium contract: frozen snapshot, FFA-only, results handoff OK")
