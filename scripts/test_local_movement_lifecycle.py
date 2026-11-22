"""Run the production slide-jump and delayed-mantle callbacks in Luau."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
source = (ROOT / "src/client/init.client.luau").read_text(encoding="utf-8")
server = (ROOT / "src/server/MovementService.luau").read_text(encoding="utf-8")
config = (ROOT / "src/shared/MovementConfig.luau").read_text(encoding="utf-8")


def section(name, following):
    start = source.index("local function " + name + "(")
    return source[start:source.index("local function " + following + "(", start)]


fixture = r"""
local vec = {}
local Vector3 = {new = function(x, y, z) return setmetatable({X=x, Y=y, Z=z}, vec) end}
vec.__add = function(a, b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
vec.__mul = function(a, n) return Vector3.new(a.X*n, a.Y*n, a.Z*n) end
local UP = Vector3.new(0, 1, 0)
local CFrame = {lookAt = function(position) return position end}
local Enum = {HumanoidStateType = {Running = "running", Jumping = "jumping"}}
local now = 10
local os = {clock = function() return now end}
local attrs = {NeonMatchPhase = "LIVE", IronYardFireEpoch = 1}
local workspace = {
    GetAttribute = function(_, key) return attrs[key] end,
    Raycast = function() return {Instance = {Position = Vector3.new(0, 1, 0), Size = Vector3.new(4, 4, 4)}} end,
}
local timer
local task = {delay = function(_, callback) timer = callback end}
local player = {}
local session = 0
local PracticeMode = {session = function() return session end,
    matches = function(_, expected) return session == expected end}
local sent = {}
local remotes = {MovementAction = {FireServer = function(_, message) table.insert(sent, message.action) end}}
local character, humanoid, root
local function replaceRig()
    character = {}
    humanoid = {Health = 100, ChangeState = function(self, value) self.state = value end}
    root = {Position = Vector3.new(0, 2, 0), Anchored = false}
end
replaceRig()
local function getCharacterParts() return character, humanoid, root end
local function getMoveDirection() return Vector3.new(1, 0, 0) end
local function applyLocalMoveSpeed() end
local function stopLocalWallRun() end
local function isMantleTarget() return true end
local function makeMovementRaycastParams() end
local localSlidingUntil = 10.4
local lastLocalSlideJumpAt, lastLocalMantleAt = -math.huge, -math.huge
local serverState = {
    sliding = true, lastSlideAt = 10, lastSlideJumpAt = -math.huge,
    lastWallRunAt = -math.huge, lastMantleAt = -math.huge, slideToken = 1,
}
local function getState() return serverState end
local function getFlatDirection() return getMoveDirection() end
local function applyMovement() end
local function sendMovementState() end
"""

checks = r"""
assert(requestSlideJump() and sent[#sent] == "SlideJump")
now += 0.23
assert(not requestSlideJump(), "A single slide cannot generate a second local boost")
localSlidingUntil = now - 0.01
assert(not requestSlideJump(), "The client must not predict a jump after the server's slide ends")

now = 10
serverSlideJump(player, {})
assert(serverState.lastSlideJumpAt == now)
now = 10.23
serverSlideJump(player, {})
assert(serverState.lastSlideJumpAt == 10, "A delayed second request must not jump from the same slide")

assert(requestMantle())
local firstRoot = root
replaceRig()
timer()
assert(root.CFrame == nil and firstRoot.CFrame == nil, "The previous life must not move the new rig")

local function interrupt(change, undo)
    now += 1
    root.CFrame = nil
    assert(requestMantle())
    change()
    timer()
    assert(root.CFrame == nil and humanoid.state ~= "running")
    undo()
end
interrupt(function() attrs.NeonMatchPhase = "DUEL_BREAK" end, function() attrs.NeonMatchPhase = "LIVE" end)
interrupt(function() attrs.IronYardFireEpoch += 1 end, function() end)
interrupt(function() session += 1 end, function() end)
interrupt(function() root.Anchored = true end, function() root.Anchored = false end)
interrupt(function() humanoid.Health = 0 end, function() humanoid.Health = 100 end)

now += 1
attrs.NeonMatchPhase = "DUEL_PREP"
assert(not requestMantle(), "Preparation must not begin local displacement")
attrs.NeonMatchPhase = "LIVE"
localSlidingUntil = now + 0.4
assert(requestMantle())
assert(not requestSlideJump(), "Starting a mantle consumes the slide-jump window")
timer()
assert(root.CFrame.Y == 6 and humanoid.state == "running", "A valid mantle still completes on the ledge")
print("IRON YARD local slide/mantle lifecycle: consumed slide and phase, epoch, rig, anchor and life checks OK")
"""

with TemporaryDirectory() as directory:
    script = Path(directory) / "movement-lifecycle.luau"
    script.write_text(
        "local MovementConfig = (function()\n" + config + "\nend)()\n" + fixture
        + section("requestSlideJump", "startBoosting")
        + section("requestMantle", "requestJumpMovement")
        + server[server.index("local function requestSlideJump("):server.index("local function setBoosting(")]
        .replace("local function requestSlideJump(", "local function serverSlideJump(", 1)
        + checks,
        encoding="utf-8",
    )
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(script)], check=True)
