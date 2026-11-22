"""Verify the production tracking target moves and cleans up as a single rig."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
fixture = r"""
local function signal()
    local handlers = {}
    return {
        Connect = function(_, fn) table.insert(handlers, fn) end,
        Once = function(_, fn) table.insert(handlers, fn) end,
        fire = function()
            for _, fn in ipairs(handlers) do fn() end
        end,
    }
end
local instances = {}
local Instance = {new = function(class)
    local item = {class = class, Destroying = signal(), Died = signal(), HealthChanged = signal()}
    function item:IsA(kind) return self.class == kind or self.class == "Part" and kind == "BasePart" end
    function item:GetChildren()
        local result = {}
        for _, child in ipairs(instances) do
            if child.Parent == self then table.insert(result, child) end
        end
        return result
    end
    function item:GetPropertyChangedSignal() return signal() end
    function item:Destroy()
        self.Destroying.fire()
        self.Parent = nil
    end
    table.insert(instances, item)
    return item
end}
local function enums()
    return setmetatable({}, {__index = function(self, key)
        local entry = enums()
        self[key] = entry
        return entry
    end})
end
local Enum = enums()
local Color3 = {fromRGB = function(...) return {...} end}
local UDim = {new = function(...) return {...} end}
local UDim2 = {new = function(...) return {...} end,
    fromOffset = function(...) return {...} end, fromScale = function(...) return {...} end}
local Vector2 = {new = function(...) return {...} end}
local Vector3, v = {}, {}
function Vector3.new(x,y,z) return setmetatable({X=x,Y=y,Z=z}, v) end
v.__add = function(a,b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
local CFrame = {new = function(position) return position end}
local TweenInfo = {new = function(...) return {...} end}
local tweens = {}
local TweenService = {Create = function(_, root, info, goal)
    local tween = {root = root, info = info, goal = goal}
    function tween:Play() self.playing = true end
    function tween:Cancel() self.playing = false end
    function tween:Destroy() self.destroyed = true end
    table.insert(tweens, tween)
    return tween
end}
local game = {GetService = function(_, name) if name == "TweenService" then return TweenService end end}
local folder, workspace = Instance.new("Folder"), {}
function folder:IsDescendantOf(world) return world == workspace end
local delayed
local task = {delay = function(_, fn) delayed = fn end}
"""
checks = r"""
local origin = Vector3.new(2300, 0, 0)
Dummy.populate(folder, origin)
assert(#folder:GetChildren() == 5 and #tweens == 0, "Existing record layouts stay static")
Dummy.addTrackingTarget(folder, origin)
assert(#folder:GetChildren() == 6 and #tweens == 1)
local track = tweens[1]
local model = track.root.Parent
assert(model.Parent == folder and track.playing and track.root.Anchored and not track.root.CanQuery)
assert(track.info[4] == -1 and track.info[5] == true, "Tracking repeats and reverses at both ends")
assert(track.goal.CFrame.X == origin.X + 14 and track.root.Position.X == origin.X - 14)
assert(track.goal.CFrame.Z == track.root.Position.Z and track.goal.CFrame.Y == track.root.Position.Y)
local welds, hitParts, humanoid = 0, 0
for _, child in ipairs(model:GetChildren()) do
    if child.class == "Humanoid" then humanoid = child end
    if child:IsA("BasePart") and child ~= track.root then
        assert(not child.Anchored and not child.CanCollide and not child.CanTouch)
        if child.Name ~= "HeadshotMarker" then hitParts += 1 end
    end
end
for _, child in ipairs(track.root:GetChildren()) do
    if child.class == "WeldConstraint" then
        assert(child.Part0 == track.root and child.Part1.Parent == model)
        welds += 1
    end
end
assert(welds == hitParts + 1 and hitParts == 6)
humanoid.Died.fire()
assert(not track.playing and delayed, "Death stops the target before respawn")
delayed()
assert(track.destroyed and #tweens == 2 and tweens[2].playing)
local successor = tweens[2].root.Parent
for _, child in ipairs(successor:GetChildren()) do
    if child.class == "Humanoid" then child.Died.fire() end
end
successor:Destroy()
delayed()
assert(#tweens == 2 and tweens[2].destroyed, "A cleared drill room must not resurrect an old tracking target")
print("IRON YARD practice target: static record layout, bounded tracking rig, death and cleanup OK")
"""

source = (ROOT / "src/server/DummyService.luau").read_text(encoding="utf-8")
practice = (ROOT / "src/server/PracticeRange.luau").read_text(encoding="utf-8")
start = practice.split("function PracticeRange.startDrill(", 1)[1].split(
    "function PracticeRange.drillId(", 1
)[0]
assert start.index("room.targets:ClearAllChildren()") < start.index("DummyService.populate(")
assert start.index("finalizeDrill(player, drill)") < start.index("DummyService.addTrackingTarget(")
with TemporaryDirectory() as directory:
    program = Path(directory) / "practice-tracking-target.luau"
    program.write_text(fixture + "\nlocal Dummy = (function()\n" + source + "\nend)()\n" + checks,
                       encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(program)], check=True)
