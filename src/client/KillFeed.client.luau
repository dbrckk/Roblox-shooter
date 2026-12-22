-- IRON YARD: authoritative elimination ticker.
-- Entries arrive from the server only; clients cannot forge another player's kill.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))
local KillFeedPolicy = require(Shared:WaitForChild("KillFeedPolicy"))
local player = Players.LocalPlayer
local remotes = require(Shared:WaitForChild("PrecisionNet")).getRemotes(false)
local gui = Instance.new("ScreenGui")
gui.Name = "NeonStrikeKillFeed"
gui.DisplayOrder = 17
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local TouchLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TouchLayout"))
local COLOR = {
    charcoal = Color3.fromRGB(43, 48, 47),
    bone = Color3.fromRGB(255, 251, 236),
    muted = Color3.fromRGB(185, 181, 156),
    amber = Color3.fromRGB(255, 178, 92),
    mint = Color3.fromRGB(126, 174, 131),
    crimson = Color3.fromRGB(224, 126, 112),
}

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

local function textLabel(parent, name, position, size, alignment, sizePx, color)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = sizePx
    label.TextColor3 = color
    label.TextXAlignment = alignment
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Text = ""
    label.Parent = parent
    return label
end

local function addEntry(info)
    if PracticeMode.active(player) then return end
    local row = KillFeedPolicy.describe(info, player.UserId)
    if not row then return end

    serial += 1
    local accent = Color3.fromRGB(table.unpack(row.accent))
    local highlight = row.headshot and COLOR.amber or accent
    local fading = {}
    local entry = Instance.new("Frame")
    entry.Name = "Elimination"
    entry.LayoutOrder = -serial
    entry.Size = touch and UDim2.new(1, -4, 0, 31)
        or UDim2.fromOffset(270, 31)
    entry.BackgroundColor3 = Color3.fromRGB(table.unpack(KillFeedPolicy.background(row.role)))
    entry.BackgroundTransparency = 0.15
    entry.BorderSizePixel = 0
    entry.Parent = frame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = entry
    local stroke = Instance.new("UIStroke")
    stroke.Color = highlight
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = entry

    -- A two-pixel side marker keeps the row readable without a large badge.
    local stripe = Instance.new("Frame")
    stripe.Name = "RoleStripe"
    stripe.Position = UDim2.fromScale(0, 0.16)
    stripe.Size = UDim2.new(0, 3, 0, 21)
    stripe.BackgroundColor3 = accent
    stripe.BackgroundTransparency = row.role == "NEUTRAL" and 0.35 or 0
    stripe.BorderSizePixel = 0
    stripe.Parent = entry
    table.insert(fading, stripe)

    local attacker = textLabel(entry, "Attacker", UDim2.fromScale(0.03, 0),
        UDim2.fromScale(0.29, 1), Enum.TextXAlignment.Right, touch and 10 or 11,
        row.role == "KILL" and COLOR.mint or COLOR.bone)
    attacker.Text = row.attacker
    table.insert(fading, attacker)

    local weapon = textLabel(entry, "Weapon", UDim2.fromScale(0.33, 0),
        UDim2.fromScale(0.18, 1), Enum.TextXAlignment.Center, touch and 9 or 10,
        row.headshot and COLOR.amber or COLOR.muted)
    weapon.Text = row.weapon
    weapon.TextScaled = true
    local weaponSize = Instance.new("UITextSizeConstraint")
    weaponSize.MaxTextSize = touch and 9 or 10
    weaponSize.MinTextSize = 6
    weaponSize.Parent = weapon
    table.insert(fading, weapon)

    local target = textLabel(entry, "Target", UDim2.fromScale(0.52, 0),
        UDim2.fromScale(0.32, 1), Enum.TextXAlignment.Left, touch and 10 or 11,
        row.role == "DEATH" and COLOR.crimson or COLOR.bone)
    target.Text = row.target
    table.insert(fading, target)

    if row.headshot then
        local badge = Instance.new("Frame")
        badge.Name = "HeadshotBadge"
        badge.AnchorPoint = Vector2.new(0, 0.5)
        badge.Position = UDim2.new(0.85, 0, 0.5, 0)
        badge.Size = UDim2.fromOffset(touch and 18 or 22, 14)
        badge.BackgroundColor3 = Color3.fromRGB(64, 48, 30)
        badge.BorderSizePixel = 0
        badge.Parent = entry
        local badgeCorner = Instance.new("UICorner")
        badgeCorner.CornerRadius = UDim.new(0, 3)
        badgeCorner.Parent = badge
        local badgeText = Instance.new("TextLabel")
        badgeText.Size = UDim2.fromScale(1, 1)
        badgeText.BackgroundTransparency = 1
        badgeText.Font = Enum.Font.GothamBold
        badgeText.Text = "HS"
        badgeText.TextSize = touch and 8 or 9
        badgeText.TextColor3 = COLOR.amber
        badgeText.Parent = badge
        table.insert(fading, badge)
        table.insert(fading, badgeText)
    end

    table.insert(entries, 1, entry)
    while #entries > MAX_ENTRIES do
        local removed = table.remove(entries)
        if removed then removed:Destroy() end
    end

    task.delay(5, function()
        if not entry.Parent then return end
        local tween = TweenService:Create(entry, TweenInfo.new(0.28), { BackgroundTransparency = 1 })
        tween:Play()
        for _, item in ipairs(fading) do
            local property = item:IsA("TextLabel") and "TextTransparency" or "BackgroundTransparency"
            local fade = TweenService:Create(item, TweenInfo.new(0.28), { [property] = 1 })
            fade:Play()
        end
        tween.Completed:Wait()
        local index = table.find(entries, entry)
        if index then table.remove(entries, index) end
        entry:Destroy()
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
