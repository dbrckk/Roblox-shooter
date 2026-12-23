-- IRON YARD / pooled local contact shadows. Cosmetic only: no collision,
-- no query, no touch, no server work and no per-frame instance creation.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Policy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ContactShadowPolicy"))
local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled

local folder = Workspace:FindFirstChild("IronYardContactShadows")
if not folder then
    folder = Instance.new("Folder")
    folder.Name = "IronYardContactShadows"
    folder.Parent = Workspace
end

local blobs = {}
for i = 1, Policy.MAX_BLOBS do
    local part = Instance.new("Part")
    part.Name = "ContactShadow" .. i
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Material = Enum.Material.SmoothPlastic
    part.Color = Color3.fromRGB(5, 8, 10)
    part.Shape = Enum.PartType.Ball
    part.Size = Vector3.new(3.2, 0.04, 3.2)
    part.Transparency = 1
    part.Parent = folder
    blobs[i] = part
end

local function rootOf(model)
    if not model or not model:IsA("Model") or not model.Parent then return nil end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not root or (humanoid and humanoid.Health <= 0) then return nil end
    return root
end

local function candidates()
    local list = {}
    local seen = {}
    local function add(model)
        if not model or seen[model] then return end
        local root = rootOf(model)
        if not root then return end
        seen[model] = true
        table.insert(list, { model = model, root = root })
    end
    add(player.Character)
    for _, candidate in ipairs(Players:GetPlayers()) do
        if candidate ~= player then add(candidate.Character) end
    end
    local bots = Workspace:FindFirstChild("NeonStrikeBots")
    if bots then
        for _, child in ipairs(bots:GetChildren()) do
            if child:IsA("Model") and child:GetAttribute("IsArenaBot") == true then add(child) end
        end
    end
    table.sort(list, function(a, b)
        local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
        if not eye then return a.root.Name < b.root.Name end
        local da = (a.root.Position - eye).Magnitude
        local db = (b.root.Position - eye).Magnitude
        if da ~= db then return da < db end
        return a.root.Name < b.root.Name
    end)
    return list
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function refresh()
    local preset = player:GetAttribute("IronYardGraphicsPreset")
    local budget = Policy.budget(preset, touch)
    for i, blob in ipairs(blobs) do
        if i > budget then blob.Transparency = 1 end
    end
    if budget <= 0 then return end
    local list = candidates()
    for i, blob in ipairs(blobs) do
        local entry = list[i]
        if i <= budget and entry then
            rayParams.FilterDescendantsInstances = { entry.model }
            local origin = entry.root.Position + Vector3.new(0, 2, 0)
            local hit = Workspace:Raycast(origin, Vector3.new(0, -7, 0), rayParams)
            if hit then
                blob.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.02, 0))
                blob.Transparency = 1 - Policy.opacity(preset)
            else
                blob.Transparency = 1
            end
        else
            blob.Transparency = 1
        end
    end
end

local lastUpdate = -math.huge
local connection = RunService.Heartbeat:Connect(function()
    local now = os.clock()
    if not Policy.shouldUpdate(now, lastUpdate) then return end
    lastUpdate = now
    local ok, err = pcall(refresh)
    if not ok then warn("[IRON YARD] contact shadow refresh skipped: " .. tostring(err)) end
end)

script.Destroying:Connect(function()
    connection:Disconnect()
    for _, blob in ipairs(blobs) do blob:Destroy() end
    table.clear(blobs)
    if folder and folder.Parent == Workspace then folder:Destroy() end
end)
