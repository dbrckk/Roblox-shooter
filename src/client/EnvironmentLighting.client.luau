-- IRON YARD / local industrial grading and nearby fixture lighting.
-- Never modifies server hitboxes, arena collision or camera controls.
-- ECO stays bright and disables all dynamic lights; mobile is strictly capped.
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Profile = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EnvironmentProfile"))
local RenderPipeline = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RenderPipelinePolicy"))
local touch = UserInputService.TouchEnabled

local function getOrCreate(name, className)
    local instance = Lighting:FindFirstChild(name)
    if instance and instance:IsA(className) then return instance end
    if instance then instance:Destroy() end
    local created = Instance.new(className)
    created.Name = name
    created.Parent = Lighting
    return created
end

local grade = getOrCreate("IronYardGrade", "ColorCorrectionEffect")
local atmosphere = getOrCreate("IronYardAtmosphere", "Atmosphere")
local bloom = getOrCreate("IronYardSunGlint", "BloomEffect")
bloom.Intensity = 0.055
bloom.Size = 16
bloom.Threshold = 1.65
bloom.Enabled = false
local sunRays = getOrCreate("IronYardSunRays", "SunRaysEffect")
sunRays.Intensity = 0.025
sunRays.Spread = 0.4
sunRays.Enabled = false

local Plan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DuelSpawnPlan"))
local YardStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("YardStyle"))
local ArenaMoodPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArenaMoodPolicy"))
local settings = nil
local function applyGraphics()
    settings = Profile.get(player:GetAttribute("IronYardGraphicsPreset"), touch)
    local arena = Workspace:GetAttribute("IronYardDuelArena")
    local palette = YardStyle.palette(arena)
    local reverbOk, reverb = pcall(function() return Enum.ReverbType[YardStyle.reverb(arena)] end)
    if reverbOk and reverb then SoundService.AmbientReverb = reverb end
    grade.Enabled = true
    grade.Brightness = settings.brightness
    grade.Contrast = settings.contrast
    grade.Saturation = settings.saturation
    grade.TintColor = Color3.fromRGB(table.unpack(palette.grade))
    atmosphere.Density = settings.density
    atmosphere.Haze = settings.haze
    atmosphere.Glare = settings.glare
    atmosphere.Color = Color3.fromRGB(table.unpack(palette.sky))
    atmosphere.Decay = Color3.fromRGB(183, 193, 202)
    bloom.Enabled = settings.bloom
    -- Keep long-distance silhouettes clear even on the highest preset.
    Lighting.ExposureCompensation = settings.exposure
    Lighting.ShadowSoftness = 0.33
    Lighting.EnvironmentDiffuseScale = 0.62
    Lighting.EnvironmentSpecularScale = palette.metal
    Lighting.ColorShift_Top = Color3.fromRGB(table.unpack(palette.sun))
    Lighting.ColorShift_Bottom = Color3.fromRGB(4, 7, 9)
    local pipeline = RenderPipeline.get(player:GetAttribute("IronYardGraphicsPreset"), touch)
    bloom.Enabled = settings.bloom and pipeline.bloomEnabled
    bloom.Intensity = pipeline.bloomIntensity
    bloom.Size = pipeline.bloomSize
    bloom.Threshold = pipeline.bloomThreshold
    grade.Brightness = pipeline.brightness
    grade.Contrast = pipeline.contrast
    local mood = ArenaMoodPolicy.get(arena)
    grade.Saturation = pipeline.saturation * mood.saturation
    Lighting.ExposureCompensation = pipeline.exposure + mood.exposure
    Lighting.ShadowSoftness = pipeline.shadowSoftness
    Lighting.EnvironmentDiffuseScale = pipeline.environmentDiffuse
    Lighting.EnvironmentSpecularScale = pipeline.environmentSpecular
    atmosphere.Density = pipeline.atmosphereDensity * mood.density
    atmosphere.Haze = pipeline.atmosphereHaze + mood.haze
    atmosphere.Glare = pipeline.atmosphereGlare
    sunRays.Enabled = pipeline.sunRays
end
local arenaConnection = Workspace:GetAttributeChangedSignal("IronYardDuelArena"):Connect(applyGraphics)
local graphicsConnection =
    player:GetAttributeChangedSignal("IronYardGraphicsPreset"):Connect(applyGraphics)
applyGraphics()

-- The arena/decor tree may stream out or be rebuilt between rounds.
-- Keep daylight grading active even if optional fixtures have not yet
-- arrived, and reconnect automatically when the folder appears.
local decor = nil
local decorAddedConnection = nil
local registered = setmetatable({}, { __mode = "k" })
local fixtures = {}

local function register(part)
    if not decor or not part:IsA("BasePart")
        or not part:IsDescendantOf(decor)
        or part:GetAttribute("IronYardLightFixture") ~= true
        or registered[part] then
        return
    end
    registered[part] = true
    table.insert(fixtures, { part = part, lamp = nil })
end

local function refreshDecor()
    local arena = Workspace:FindFirstChild("NeonStrikeArena")
    local current = arena and arena:FindFirstChild("NeonStrikeDecor")
    local hall=Plan.halls[Workspace:GetAttribute("IronYardDuelArena")]
    if hall then current=Workspace:FindFirstChild(hall.name) end
    if current == decor then return end

    if decorAddedConnection then
        decorAddedConnection:Disconnect()
        decorAddedConnection = nil
    end
    -- Destroy lights from the obsolete arena before dropping its Parts.
    -- A weak-key registry alone cannot release entries still in fixtures.
    for _, entry in ipairs(fixtures) do
        if entry.lamp then entry.lamp:Destroy() end
    end
    table.clear(fixtures)
    table.clear(registered)
    decor = current
    if decor then
        decorAddedConnection = decor.DescendantAdded:Connect(register)
        for _, descendant in ipairs(decor:GetDescendants()) do
            register(descendant)
        end
    end
end
refreshDecor()

script.Destroying:Connect(function()
    arenaConnection:Disconnect()
    graphicsConnection:Disconnect()
    if decorAddedConnection then decorAddedConnection:Disconnect() end
    for _, entry in ipairs(fixtures) do
        if entry.lamp then entry.lamp:Destroy() end
    end
    table.clear(fixtures)
end)

local function tuneLocalSpot(lamp, part)
    -- Warehouse: restrained warm task lighting for material relief.
    -- Catwalk: neutral-cool work lamps preserving enemy silhouettes.
    local role = part:GetAttribute("IronYardLightRole")
    local style = Profile.fixtureStyle(role,
        player:GetAttribute("IronYardGraphicsPreset"), touch)
    if not style then return end
    lamp.Color = Color3.fromRGB(style.red, style.green, style.blue)
    lamp.Angle = style.angle
    lamp.Range = style.range
    lamp.Brightness = style.brightness
end

local function createLocalSpot(part)
    local lamp = Instance.new("SpotLight")
    lamp.Name = "IronYardLocalSpot"
    lamp.Face = Enum.NormalId.Bottom
    lamp.Shadows = false
    tuneLocalSpot(lamp, part)
    lamp.Parent = part
    return lamp
end

-- 13 fixtures maximum, updated only once per 1.2 seconds. Light selection
-- follows the local camera and never consumes replicated server work.
local function updateFixtures()
    local camera = Workspace.CurrentCamera
    if not camera or not settings or not decor then return end

    local distances = {}
    -- Clean up streamed-out or replaced fixtures instead of accumulating
    -- stale entries during long sessions and arena reloads.
    for i = #fixtures, 1, -1 do
        local entry = fixtures[i]
        if not entry.part:IsDescendantOf(decor) then
            if entry.lamp then entry.lamp:Destroy() end
            registered[entry.part] = nil
            table.remove(fixtures, i)
        end
    end
    local eye = camera.CFrame.Position
    for _, entry in ipairs(fixtures) do
        distances[#distances + 1] = (entry.part.Position - eye).Magnitude
    end
    local selected = Profile.activeFixtureIndices(distances,
        player:GetAttribute("IronYardGraphicsPreset"), touch)
    for index, entry in ipairs(fixtures) do
        if selected[index] then
            if not entry.lamp then entry.lamp = createLocalSpot(entry.part) end
            -- Refresh in place after ECO/BAL/QUALITY changes: no light
            -- accumulation and no stale brightness when settings change.
            tuneLocalSpot(entry.lamp, entry.part)
            entry.lamp.Enabled = true
        elseif entry.lamp then
            entry.lamp.Enabled = false
        end
    end
end

while script.Parent do
    refreshDecor()
    updateFixtures()
    task.wait(1.2)
end
