-- IRON YARD / pooled footstep, slide and landing dust.
-- Client-local cosmetics: no collision, no query, no touch, no shadow, no
-- light, no Tween, no Debris, no network and no server gameplay read.
-- The pool is driven by the existing MovementAudio update: when no puff is
-- alive, `step` returns after a single table lookup.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Policy = require(Shared:WaitForChild("FootstepDustPolicy"))
local SurfaceProfile = require(Shared:WaitForChild("CombatVfxProfile"))

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled

local Dust = {}

local folder = nil
local puffs = {}
local active = {}
local activeCount = 0
local lastEmitAt = {}
local serial = 0

local function currentPreset()
    local preset = player:GetAttribute("IronYardGraphicsPreset")
    return type(preset) == "string" and preset or "BALANCED"
end

local function ensurePart(index)
    if not folder or folder.Parent ~= Workspace then
        folder = Workspace:FindFirstChild("IronYardFootstepDust")
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = "IronYardFootstepDust"
            folder.Parent = Workspace
        end
    end
    local record = puffs[index]
    if record and record.part then
        if record.part.Parent == folder then return record end
        -- A streamed or reset Workspace can detach the part: rebuild it
        -- rather than writing to an orphan instance.
        record.part:Destroy()
        record.part = nil
    end
    local part = Instance.new("Part")
    part.Name = "FootstepDust" .. index
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Massless = true
    part.Material = Enum.Material.SmoothPlastic
    part.Shape = Enum.PartType.Ball
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Transparency = 1
    part.Size = Vector3.new(0.4, 0.22, 0.4)
    part.Parent = folder
    if not record then
        record = {}
        puffs[index] = record
    end
    record.part = part
    return record
end

local function hide(index)
    local record = puffs[index]
    active[index] = nil
    if activeCount > 0 then activeCount -= 1 end
    if record and record.part then
        record.part.Transparency = 1
    end
end

-- `floorName` is the Humanoid.FloorMaterial name; the shared surface identity
-- decides whether that floor is loose enough to lift dust at all. `position`
-- is the ground point under the character supplied by the movement update.
function Dust.emit(kind, floorName, position, strength)
    if type(floorName) ~= "string" or typeof(position) ~= "Vector3" then return end
    local budget = Policy.budget(currentPreset(), touch)
    if budget <= 0 then return end
    local spec = Policy.puff(kind, SurfaceProfile.surfaceKind(floorName), strength)
    if not spec then return end
    local now = os.clock()
    if not Policy.shouldEmit(kind, now, lastEmitAt[kind]) then return end
    local index = Policy.slot(active, budget)
    if not index then return end
    lastEmitAt[kind] = now
    serial += 1
    local record = ensurePart(index)
    local part = record.part
    local side = ((serial % 3) - 1) * 0.16
    local base = Vector3.new(position.X + side, position.Y + 0.08, position.Z + side * 0.5)
    part.Color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
    part.Size = Vector3.new(spec.size, spec.size * 0.55, spec.size)
    part.CFrame = CFrame.new(base)
    part.Transparency = 1 - spec.opacity
    record.base = base
    record.size = spec.size
    record.opacity = spec.opacity
    record.rise = spec.rise
    record.life = spec.life
    record.startedAt = now
    if active[index] ~= true then
        active[index] = true
        activeCount += 1
    end
end

-- Advance every live puff from absolute time: no per-frame allocation and a
-- background pause simply expires old puffs instead of replaying them.
function Dust.step(now)
    if activeCount <= 0 then return end
    -- Switching to ECO stops the cosmetic layer immediately.
    if Policy.budget(currentPreset(), touch) <= 0 then
        Dust.clear()
        return
    end
    for index = 1, Policy.MAX_PUFFS do
        if active[index] == true then
            local record = puffs[index]
            local part = record and record.part
            if not part or not part.Parent then
                hide(index)
            else
                local age = now - record.startedAt
                if age < 0 then age = 0 end
                if age >= record.life then
                    hide(index)
                else
                    local t = age / record.life
                    local size = record.size * (1 + 0.55 * t)
                    part.Size = Vector3.new(size, size * 0.55, size)
                    part.CFrame = CFrame.new(
                        record.base.X,
                        record.base.Y + record.rise * age + 0.06 * t,
                        record.base.Z)
                    part.Transparency = 1 - record.opacity * (1 - t * t)
                end
            end
        end
    end
end

-- Hide every live puff immediately (used by the movement reset on respawn or
-- when the graphics preset drops to ECO).
function Dust.clear()
    for index = 1, Policy.MAX_PUFFS do
        if active[index] == true then hide(index) end
    end
    activeCount = 0
    table.clear(lastEmitAt)
end

return Dust
