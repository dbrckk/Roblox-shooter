"""Exercise the actual Sorting Bay builder with standalone Luau scene objects."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]

fixture = r"""
local function autoTable()
    return setmetatable({}, {__index = function(self, key)
        local value = autoTable()
        self[key] = value
        return value
    end})
end
local Workspace = {}
local ReplicatedStorage = {WaitForChild = function(self, name) return name == "Shared" and self or name end}
local game = {GetService = function(_, name)
    return ({Workspace = Workspace, ReplicatedStorage = ReplicatedStorage})[name]
end}
local Enum = autoTable()
local Color3, Vector2, UDim2 = {fromRGB = function(...) return {...} end},
    {new = function(...) return {...} end}, {fromScale = function(...) return {...} end}
local v = {}
local Vector3 = {new = function(x, y, z) return setmetatable({X = x, Y = y, Z = z}, v) end}
v.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
local instances = {}
local Instance = {new = function(class)
    local part = {class = class, attributes = {}}
    function part:SetAttribute(key, value) self.attributes[key] = value end
    table.insert(instances, part)
    return part
end}
local script = {Parent = ReplicatedStorage}
local function require(name)
    return ({DuelSpawnPlan = DuelSpawnPlan, WorldPbrMaterials = {apply = function(part, key)
        part.pbr = key
    end}})[name]
end
"""

checks = r"""
local function near(value, expected)
    return math.abs(value - expected) < 1e-6
end
SortingBay.build()
local bay = DuelSpawnPlan.SortingBay
local marks, rollers, plaques, props, colliders = {}, 0, 0, {}, 0
for _, part in ipairs(instances) do
    if part.class == "Part" then
        if part.CanCollide or part.CanQuery then colliders += 1 end
        if part.Name == "Duel spawn marking" then
            table.insert(marks, part)
            assert(part.Position.Y < 0.05)
        end
        if part.Name == "Conveyor roller" then
            rollers += 1
            assert(near(part.Position.X, bay.originX))
            assert(part.Position.Y - part.Size.Y / 2 >= bay.covers[1].h - 0.01)
            assert(part.Position.Y + part.Size.Y / 2 <= bay.covers[1].h + 0.12)
        end
        if part.Name == "Conveyor identification" then plaques += 1 end
        if part.Parent.Name == "Sorting Bay dressing" then
            props[part.Name] = (props[part.Name] or 0) + 1
            assert(part.Anchored and not part.CanCollide and not part.CanQuery
                and not part.CanTouch and not part.CastShadow,
                "New scene art cannot add shot blocks, physics contacts or dynamic shadows")
        end
    end
end
assert(colliders == 15, "Existing collider inventory includes the unchanged arena shell and seven covers")
assert(rollers >= 7 and plaques == 2, "The conveyor must read as machinery from both ends")
assert(props["Cargo seam"] and props["Pallet skid"] and props["Cabinet vent"],
    "Each mirrored cover family must have a distinct finish")
assert(#marks == #bay.pads * 2, "Every authored spawn needs matching markings")
for _, pad in ipairs(bay.pads) do
    local found = 0
    for _, mark in ipairs(marks) do
        if near(mark.Position.X - bay.originX, pad.x) and near(math.abs(mark.Position.Z - pad.z), 3) then
            found += 1
        end
    end
    assert(found == 2, "Markings must stay aligned when spawn positions change")
end
local detailCount = 0
for _, count in pairs(props) do detailCount += count end
assert(detailCount <= 48, "Scene art is bounded on mobile")
local firstBuildCount = #instances
SortingBay.build()
assert(#instances == firstBuildCount, "Rematches cannot duplicate the arena")
print("IRON YARD Sorting Bay scene: mirrored props, aligned markings, unchanged gameplay colliders and detail cap OK")
"""


def module(name, source):
    return f"local {name} = (function()\n{source}\nend)()\n"


with TemporaryDirectory() as directory:
    program = Path(directory) / "sorting-bay-scene.luau"
    program.write_text(
        module("DuelSpawnPlan", (ROOT / "src/shared/DuelSpawnPlan.luau").read_text(encoding="utf-8"))
        + fixture
        + module("SortingBay", (ROOT / "src/server/SortingBay.luau").read_text(encoding="utf-8"))
        + checks,
        encoding="utf-8",
    )
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(program)], check=True)
