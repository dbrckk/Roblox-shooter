-- IRON YARD: authoritative elimination ticker.
-- Entries arrive from the server only; clients cannot forge another player's kill.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PracticeMode = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PracticeMode"))
local player = Players.LocalPlayer
local remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PrecisionNet")).getRemotes(false)
local gui = Instance.new("ScreenGui")
gui.Name = "NeonStrikeKillFeed"
gui.DisplayOrder = 17
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local TouchLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TouchLayout"))
local touch = UserInputService.TouchEnabled
local frame = Instance.new("Frame")
frame.Name = "Feed"
frame.AnchorPoint = touch and Vector2.new(0, 0) or Vector2.new(1, 0)
frame.Position = touch and UDim2.fromOffset(60, 138) or UDim2.new(1, -12, 0, 92)
frame.Size = touch and UDim2.fromOffset(200, 72) or UDim2.fromOffset(290, 165)
frame.BackgroundTransparency = 1
frame.Parent = gui

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = touch and Enum.HorizontalAlignment.Left
    or Enum.HorizontalAlignment.Right
layout.VerticalAlignment = Enum.VerticalAlignment.Top
layout.Padding = UDim.new(0, 5)
layout.Parent = frame

local entries = {}
local serial = 0
local MAX_ENTRIES = touch and 2 or 4

local function updateFeedLayout()
    gui.Enabled = not PracticeMode.active(player)
    if not touch then return end
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local lane = TouchLayout.readouts(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
    frame.Size = UDim2.fromOffset(lane.feedWidth, 72)
    frame.Position = UDim2.fromOffset(lane.x, lane.feedY)
    frame.Visible = lane.feed
        and Workspace:GetAttribute("NeonMatchPhase") == "LIVE"
        and gui.Parent:GetAttribute("IronYardBriefingOpen") ~= true
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateFeedLayout)
local matchConnection =
    Workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(updateFeedLayout)
local briefingConnection =
    gui.Parent:GetAttributeChangedSignal("IronYardBriefingOpen"):Connect(updateFeedLayout)

-- CurrentCamera can be replaced repeatedly across respawns. Keeping each
-- old ViewportSize listener retains dead Camera instances for the session.
local cameraConnection = nil
local function reconnectCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal(
            "ViewportSize"):Connect(updateFeedLayout)
    end
    updateFeedLayout()
end
local currentCameraConnection = Workspace:GetPropertyChangedSignal(
    "CurrentCamera"):Connect(reconnectCamera)
reconnectCamera()
player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(updateFeedLayout)

local function addEntry(info)
    if PracticeMode.active(player) then return end
    if typeof(info) ~= "table" or typeof(info.attacker) ~= "string" or typeof(info.target) ~= "string" then
        return
    end
    serial += 1
    local row = Instance.new("Frame")
    row.Name = "Elimination"
    row.LayoutOrder = -serial
    row.Size = touch and UDim2.new(1, -4, 0, 31)
        or UDim2.fromOffset(270, 31)
    local mine = info.attackerId == player.UserId
    local lost = info.targetId == player.UserId
    row.BackgroundColor3 = mine and Color3.fromRGB(24, 81, 69)
        or lost and Color3.fromRGB(103, 45, 37) or Color3.fromRGB(43, 48, 47)
    row.BackgroundTransparency = 0.15
    row.BorderSizePixel = 0
    row.Parent = frame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = row
    local stroke = Instance.new("UIStroke")
    stroke.Color = info.headshot and Color3.fromRGB(255, 178, 92) or Color3.fromRGB(185, 181, 156)
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = row

    local text = Instance.new("TextLabel")
    text.BackgroundTransparency = 1
    text.Size = UDim2.new(1, -14, 1, 0)
    text.Position = UDim2.fromOffset(7, 0)
    text.Font = Enum.Font.GothamBold
    text.TextColor3 = Color3.fromRGB(255, 251, 236)
    text.TextSize = 11
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.TextTruncate = Enum.TextTruncate.AtEnd
    local function short(name)
        local boundary = utf8.offset(name, touch and 8 or 16)
        return boundary and boundary <= #name and name:sub(1, boundary - 1) .. "…" or name
    end
    local tag = info.headshot and (touch and "HS  " or "HEADSHOT  ") or ""
    text.Text = tag .. (mine and "YOU" or short(info.attacker)) .. "  >  "
        .. (lost and "YOU" or short(info.target))
    text.Parent = row

    table.insert(entries, 1, row)
    while #entries > MAX_ENTRIES do
        local removed = table.remove(entries)
        if removed then removed:Destroy() end
    end

    task.delay(5, function()
        if not row.Parent then return end
        local tween = TweenService:Create(row, TweenInfo.new(0.28), { BackgroundTransparency = 1 })
        local fade = TweenService:Create(text, TweenInfo.new(0.28), { TextTransparency = 1 })
        tween:Play()
        fade:Play()
        tween.Completed:Wait()
        local index = table.find(entries, row)
        if index then table.remove(entries, index) end
        row:Destroy()
    end)
end

local killFeedConnection = remotes.KillFeed.OnClientEvent:Connect(addEntry)

script.Destroying:Connect(function()
    killFeedConnection:Disconnect()
    currentCameraConnection:Disconnect()
    matchConnection:Disconnect()
    briefingConnection:Disconnect()
    if cameraConnection then cameraConnection:Disconnect() end
    for _, row in ipairs(entries) do row:Destroy() end
    table.clear(entries)
    gui:Destroy()
end)
