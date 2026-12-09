#!/usr/bin/env python3
"""Static contract for the IRON YARD full match scoreboard.

The Luau suite proves the pure visibility and normalisation matrix. This
contract proves the live wiring: the server publishes every ranked row while
keeping the top-three podium untouched, the client consumes that roster
through ScoreboardPolicy, and no new remote, RenderStepped loop or gameplay
write was introduced. It also reports whether CI runs the Luau suite.
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition, description):
    if not condition:
        raise AssertionError(description)


def function_body(src, name):
    match = re.search(rf"^(?:local function {name}\(|function {name}\()", src, re.M)
    require(match is not None, f"Missing function `{name}`")
    tail = src[match.end():]
    following = re.search(
        r"^(?:local function \w+\(|function [\w.:]+\(|script\.Destroying)",
        tail, re.M)
    end = match.end() + following.start() if following else len(src)
    return src[match.start():end]


server = read("src/server/MatchService.luau")
policy = read("src/shared/ScoreboardPolicy.luau")
client = read("src/client/Scoreboard.client.luau")
tests = read("scripts/test_scoreboard_policy.luau")
workflow = read(".github/workflows/rojo-build.yml")

# 1. The server publishes a complete, separately cached roster.
for needle in (
    'Workspace:SetAttribute("IronYardRoster", payload)',
    "local lastRosterPayload = nil",
    "if payload ~= lastRosterPayload then",
    "local MAX_ROSTER_ROWS = 20",
    "local MAX_ROSTER_NAME = 22",
    "local MAX_ROSTER_STAT = 999999",
):
    require(needle in server, f"Server roster publication missing: {needle}")
require(server.count('SetAttribute("IronYardRoster"') == 1,
        "The roster attribute must have exactly one writer")
require("publishStandings()\n    publishRoster()" in server,
        "Every match publish must refresh the podium and the roster together")

roster = function_body(server, "rankedRoster")
require("#rows >= MAX_ROSTER_ROWS then break" in roster,
        "The published roster must be capped at 20 rows")
require('phase == "RESULTS" and finalResult or currentStandings()' in roster,
        "RESULTS must publish the frozen final standings, never a recalculation")
for field in ("name = rosterName(entry.name)",
              "eliminations = rosterCount(entry.eliminations)",
              "deaths = rosterCount(entry.deaths)",
              "bot = bot",
              "userId = userId",
              "members = rosterMembers(entry.members, bot, userId)",
              "rank = rosterRank(entry.rank, index)"):
    require(field in roster, f"Roster row lost a sanitised field: {field}")
require("local function rosterMembers(value, isBot, userId)" in server,
        "2v2 teams must publish bounded member ids")
require("table.insert(aMembers, duel.players[3].UserId)" in server,
        "2v2 co-teammate identity is missing from the duel rows")
require("utf8.offset(name, MAX_ROSTER_NAME + 1)" in server,
        "Roster names must be bounded without splitting UTF-8 characters")
require("math.clamp(math.floor(rank), 1, MAX_ROSTER_ROWS)" in server,
        "Roster ranks must be bounded to the public row range")
require("math.min(math.floor(amount), MAX_ROSTER_STAT)" in server,
        "Roster statistics must be bounded non-negative integers")

# 2. The legacy top-three contract for TacticalHud is strictly unchanged.
podium = function_body(server, "rankedStandings")
require("phase == \"RESULTS\" and finalResult or currentStandings()" in podium,
        "The podium must still use the frozen RESULTS snapshot")
require("for i = 1, math.min(3, #result.standings) do" in podium,
        "IronYardStandings must still publish exactly the top three rows")
require('Workspace:SetAttribute("IronYardStandings", payload)' in
        function_body(server, "publishStandings"),
        "The legacy podium attribute writer was removed")
require(server.count('SetAttribute("IronYardStandings"') == 1,
        "IronYardStandings must keep a single writer")
require("IronYardRoster" not in podium,
        "The full roster must never leak into the podium payload")

# 3. No gameplay, collision or remote authority was added.
require('Instance.new("RemoteEvent")' not in server
        and 'Instance.new("RemoteFunction")' not in server,
        "The scoreboard must not create a new remote")
require("FireServer" not in client and "FireAllClients" not in client,
        "The scoreboard client must never send or broadcast network events")
require("SetAttribute" not in client,
        "The scoreboard client must never write replicated state")

# 4. The shared policy is pure and owns every display decision.
for needle in ("function ScoreboardPolicy.visible(",
               "function ScoreboardPolicy.rows(",
               "function ScoreboardPolicy.modeLabel(",
               "function ScoreboardPolicy.limitLabel(",
               "ScoreboardPolicy.MAX_ROWS = 20",
               "ScoreboardPolicy.MAX_NAME_LENGTH = 22"):
    require(needle in policy, f"ScoreboardPolicy contract missing: {needle}")
for forbidden in ("game:GetService", "Instance.new", "RemoteEvent", "require("):
    require(forbidden not in policy,
            f"ScoreboardPolicy must stay pure; found `{forbidden}`")
for phase in ("COUNTDOWN", "LIVE", "RESULTS", "DUEL_PREP", "DUEL_BREAK"):
    require(f"{phase} = true" in policy, f"Phase is not displayable: {phase}")
require("WAITING" not in policy,
        "WAITING must never appear in the displayable phase set")
require("safeMembers(entry.members, bot)" in policy,
        "Team membership must be normalised by the pure policy")
require("table.find(members, ownId)" in policy,
        "Both 2v2 teammates must be recognised as the local row")

# 5. Client UI structure and input contract.
results = read("src/client/RoundResults.client.luau")
require("gui.DisplayOrder = 30" in results,
        "Results card order changed; the scoreboard stacking assumption is stale")
require("gui.DisplayOrder = 31" in client,
        "The open scoreboard must stack above the RESULTS card (order 30)")
require("gui.DisplayOrder = 32" not in client,
        "The scoreboard must stay below the SETTINGS overlay (order 32)")
for needle in (
    "gui.DisplayOrder = 31",
    "gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets",
    'WaitForChild("ScoreboardPolicy")',
    "ScoreboardPolicy.visible(",
    "ScoreboardPolicy.rows(",
    "ScoreboardPolicy.modeLabel(",
    "ScoreboardPolicy.limitLabel(",
    'panel.Name = "MatchScoreboard"',
    "local PANEL_WIDTH = 520",
    "local PANEL_HEIGHT = 320",
    'title.Text = "MATCH SCOREBOARD"',
    'Text = "RANK"',
    'Text = "OPERATOR"',
    'Text = "ELIMS"',
    'Text = "DEATHS"',
    "local panelScale = Instance.new(\"UIScale\")",
    "panelScale.Scale = math.clamp(math.min(",
):
    require(needle in client, f"Scoreboard client structure missing: {needle}")

for needle in (
    'playerGui:GetAttribute("IronYardBriefingOpen") == true',
    'playerGui:GetAttribute("IronYardSettingsOpen") == true',
    "PracticeMode.active(player)",
    "not GuiService.MenuIsOpen",
    "GuiService.MenuOpened",
    "GuiService.MenuClosed",
):
    require(needle in client, f"Scoreboard gating missing: {needle}")

for needle in (
    "Enum.KeyCode.Tab",
    "Enum.KeyCode.ButtonSelect",
    "UserInputService.InputBegan",
    "UserInputService.InputEnded",
    "UserInputService.WindowFocusReleased",
    'touchButton.Name = "ScoreButton"',
    'touchButton.Text = "SCORE"',
    "UDim2.fromOffset(64, 24)",
    "UDim2.new(0.5, 0, 0, 92)",
    "UserInputService.TouchEnabled",
    "viewportWidth >= 480",
):
    require(needle in client, f"Scoreboard input contract missing: {needle}")

# 6. Attribute-driven refresh, reusable rows, no per-frame work.
for needle in (
    'GetAttributeChangedSignal("IronYardRoster")',
    '"NeonMatchPhase", "NeonMatchTimeLeft", "NeonMatchScoreLimit"',
    '"IronYardMatchMode", "IronYardDuelSize"',
    'GetAttributeChangedSignal("IronYardBriefingOpen")',
    'GetAttributeChangedSignal("IronYardSettingsOpen")',
    "rosterDirty = true",
    "rosterDirty = false",
    "for index = 1, ScoreboardPolicy.MAX_ROWS do",
    "table.insert(connections",
):
    require(needle in client, f"Scoreboard refresh wiring missing: {needle}")
for forbidden in ("RenderStepped", "BindToRenderStep", "Heartbeat",
                  "RunService", "PrecisionNet"):
    require(forbidden not in client,
            f"Scoreboard must avoid per-frame/remote work; found `{forbidden}`")
require(client.count("JSONDecode") == 1,
        "The roster must be decoded in exactly one place, never per frame")

render = function_body(client, "renderRows")
refresh = function_body(client, "refresh")
require("Instance.new" not in render,
        "Render rows must mutate the 20 reused widgets, never create instances")
require("Instance.new" not in refresh,
        "Refresh must never allocate row instances")
require("widget.frame.Visible = true" in render
        and "widget.frame.Visible = false" in render,
        "Reused rows must be hidden when the roster shrinks")
require("entry.own and COLOR.green" in render,
        "The local player's row must be highlighted")
require("entry.rank <= 3" in render,
        "The top three rows must be visually accented")
require("entry.bot and COLOR.bot" in render
        and 'name:match("^%[BOT%]")' in render,
        "Bots must be greyed and tagged [BOT]")
require("script.Destroying" in client and "gui:Destroy()" in client,
        "The scoreboard must disconnect and destroy on script removal")

# 7. The executable suite covers the required matrix.
for needle in (
    "Policy.visible(",
    "Policy.rows(",
    "Policy.MAX_ROWS",
    "Policy.MAX_NAME_LENGTH",
    "Policy.MAX_STAT",
    "0 / 0",
    "1 / 0",
    "Briefing must hide the board",
    "Practice must hide the board",
    "Settings must hide the board",
    "Co-teammate owns the captain row",
    "Roster is capped at 20 rows",
    "UTF-8 names are bounded without splitting a character",
    "FIRST TO 15 ELIMS",
    "FIRST TO 5 ROUNDS",
):
    require(needle in tests, f"Luau scoreboard suite missing: {needle}")

# 8. CI wiring is verified but never modified here. Report honestly when the
# workflow still lacks the suite: the repository owner adds it manually.
CI_LINE = "./luau scripts/test_scoreboard_policy.luau"
ci_ready = CI_LINE in workflow
if ci_ready:
    print("CI: rojo-build.yml runs scripts/test_scoreboard_policy.luau: OK")
else:
    print("WARNING: .github/workflows/rojo-build.yml does not yet run "
          "scripts/test_scoreboard_policy.luau; workflow left untouched "
          "(owner will add the line).")

print("IRON YARD scoreboard contract: full roster, frozen results, untouched "
      "top three, pure policy, ATTRIBUTE refresh, TAB/SELECT/SCORE input, "
      "no remote or per-frame work: OK")
