-- IRON YARD / local ambient dust, embers or mist per arena.
-- Purely cosmetic and pooled: no collision, query, touch, raycast, light,
-- Tween, Debris or network. Nothing here is replicated or authoritative.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled
local Policy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArenaAmbiencePolicy"))

local slots = {}
local activeIndices = {}
local animationConnection = nil
local nextStepAt = 0
local spawnIndex = 0
local folder = nil

local function ambienceFolder()
    if folder and folder.Parent then return folder end
    folder = Workspace:FindFirstChild("IronYardAmbience")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "IronYardAmbience"
        folder.Parent = Workspace
    end
    return folder
end

-- One shared 30 Hz updater exists only while at least one mote is alive.
-- An idle client keeps no RenderStepped callback for this feature.
local function stopLoop()
    if animationConnection then
        animationConnection:Disconnect()
        animationConnection = nil
    end
end

local function step()
    local now = os.clock()
    if now < nextStepAt then return end
    nextStepAt = now + 1 / 30
    local cap = Policy.budget(player:GetAttribute("IronYardGraphicsPreset"), touch)
    local alive = false
    for index in pairs(activeIndices) do
        local slot = slots[index]
        local progress = slot and Policy.sample(slot, now, index <= cap)
        local mote = slot and slot.part
        if progress and mote then
            alive = true
            local fade = Policy.fade(progress)
            mote.CFrame = CFrame.new(slot.fromPosition:Lerp(slot.toPosition, progress))
            mote.Size = Vector3.new(1, 1, 1) * (slot.size * (1 + progress * 0.6))
            mote.Transparency = 1 - slot.opacity * fade
        else
            activeIndices[index] = nil
            if mote and mote.Parent then mote.Parent = nil end
        end
    end
    if not alive then stopLoop() end
end

local function ensureLoop()
    if animationConnection then return end
    animationConnection = RunService.RenderStepped:Connect(step)
end

local function retireAll()
    Policy.retireAll(slots)
    for index in pairs(activeIndices) do
        local slot = slots[index]
        if slot and slot.part and slot.part.Parent then slot.part.Parent = nil end
        activeIndices[index] = nil
    end
    stopLoop()
end

local function emitOne()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local cap = Policy.budget(player:GetAttribute("IronYardGraphicsPreset"), touch)
    if cap <= 0 then return end
    local now = os.clock()
    local slot, index = Policy.claim(slots, now, cap)
    if not slot then return end
    local profile = Policy.profile(Workspace:GetAttribute("IronYardDuelArena"))
    spawnIndex += 1
    if spawnIndex > 997 then spawnIndex = 1 end
    local dx, dy, dz = Policy.spawnOffset(spawnIndex)
    local origin = camera.CFrame.Position + Vector3.new(dx, dy, dz)
    local driftX, driftZ = Policy.driftDirection(spawnIndex)
    slot.startedAt = now
    slot.expiresAt = now + profile.life
    slot.size = profile.size
    slot.opacity = profile.opacity
    slot.fromPosition = origin
    slot.toPosition = origin + Vector3.new(
        driftX * profile.drift * profile.life,
        profile.rise * profile.life,
        driftZ * profile.drift * profile.life)

    local mote = slot.part
    if not mote then
        mote = Instance.new("Part")
        mote.Name = "IronYardAmbientMote"
        mote.Shape = Enum.PartType.Ball
        mote.Material = Enum.Material.SmoothPlastic
        mote.Anchored = true
        mote.CanCollide = false
        mote.CanQuery = false
        mote.CanTouch = false
        mote.CastShadow = false
        slot.part = mote
    end
    mote.Color = Color3.fromRGB(profile.red, profile.green, profile.blue)
    mote.Size = Vector3.new(1, 1, 1) * profile.size
    mote.Transparency = 1
    mote.CFrame = CFrame.new(origin)
    mote.Parent = ambienceFolder()
    activeIndices[index] = true
    ensureLoop()
end

-- A pending emission loop stays alive for the whole session, but it only
-- allocates Parts at the preset cadence and never polls every frame.
task.spawn(function()
    while script.Parent do
        local interval = Policy.interval(player:GetAttribute("IronYardGraphicsPreset"), touch)
        if interval <= 0 then
            retireAll()
            task.wait(0.5)
        else
            emitOne()
            task.wait(interval)
        end
    end
end)

local arenaConnection = Workspace:GetAttributeChangedSignal("IronYardDuelArena"):Connect(retireAll)
local presetConnection =
    player:GetAttributeChangedSignal("IronYardGraphicsPreset"):Connect(function()
        if Policy.budget(player:GetAttribute("IronYardGraphicsPreset"), touch) <= 0 then
            retireAll()
        end
    end)

script.Destroying:Connect(function()
    arenaConnection:Disconnect()
    presetConnection:Disconnect()
    stopLoop()
    for _, slot in ipairs(slots) do
        if slot.part then slot.part:Destroy() end
    end
    table.clear(activeIndices)
    table.clear(slots)
    if folder and folder.Parent == Workspace then folder:Destroy() end
end)
