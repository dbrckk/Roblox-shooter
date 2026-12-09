"""Static contract for the shared combat medal labels and first blood."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition, description="combat medal contract"):
    if not condition:
        raise AssertionError(description)


policy = read("src/shared/CombatMedalPolicy.luau")
server = read("src/server/CombatAwards.luau")
workflow = read(".github/workflows/rojo-build.yml")

for forbidden in ("game:GetService", "Instance.new", "Workspace", "Players", "RemoteEvent"):
    require(forbidden not in policy, f"CombatMedalPolicy must stay pure: {forbidden}")
for needle in ("function CombatMedalPolicy.medal(", '"FIRST BLOOD"',
               '"MULTI-KILL"', '"TRIPLE KILL"', '"DOUBLE KILL"',
               '"UNSTOPPABLE"', '"DOMINATING"', '"RAMPAGE"',
               '"ON A ROLL"', '"HEADSHOT"', '"ELIMINATION"'):
    require(needle in policy, f"Medal label missing: {needle}")

require('WaitForChild("CombatMedalPolicy")' in server)
require("local firstBloodAwarded = false" in server)
require("local firstBlood = not firstBloodAwarded" in server)
require("if firstBlood then firstBloodAwarded = true end" in server)
require("CombatMedalPolicy.medal(state.chain, state.streak," in server)
require("headshot == true, firstBlood)" in server)
reset = server.split("function CombatAwards.resetRound()", 1)[1].split(
    "\nfunction CombatAwards.start()", 1)[0]
require("firstBloodAwarded = false" in reset,
        "Every new round must restart first blood")
require('firstBloodAwarded = false' in server.split(
    "function CombatAwards.start()", 1)[0], "First blood is server-scoped module state")

# First blood is presentation only: no reward or score formula changes.
points = server.split("local points =", 1)[1].split("\n", 1)[0]
require("100" in points and "headshot" in points,
        "The XP formula must keep its existing inputs")
require("firstBlood" not in points,
        "First blood must not silently add XP")

require("./luau scripts/test_combat_medal_policy.luau" in workflow,
        "CI must run the combat medal policy suite")
print("IRON YARD combat medal contract: first blood, shared labels and round reset OK")
