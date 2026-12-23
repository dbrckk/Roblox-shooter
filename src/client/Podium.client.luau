-- IRON YARD: end-of-match FFA podium.
-- Every value comes from the frozen server snapshot IronYardFinalStandings.
-- This screen is presentation only: it never writes scores or creates remotes.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))
local PodiumPolicy = require(Shared:WaitForChild("PodiumPolicy"))
local HudFit = require(Shared:WaitForChild("HudFit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "IronYardPodium"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.Parent = playerGui

local COLOR = {
    backdrop = Color3.fromRGB(10, 14, 14),
    bone = Color3.fromRGB(244, 239, 223),
    muted = Color3.fromRGB(165, 174, 166),
    amber = Color3.fromRGB(233, 185, 104),
    green = Color3.fromRGB(139, 205, 155),
    slate = Color3.fromRGB(52, 62, 60),
}

local backdrop = Instance.new("Frame")
backdrop.Name = "PodiumBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = COLOR.backdrop
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.Visible = false
backdrop.Active = false
backdrop.Parent = gui

local content = Instance.new("Frame")
content.Name = "PodiumContent"
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.48)
content.Size = UDim2.fromOffset(700, 430)
content.BackgroundTransparency = 1
content.Active = false
content.Visible = false
content.Parent = gui
local contentScale = Instance.new("UIScale")
contentScale.Parent = content

local function label(name, pos, size, textSize, color)
    local entry = Instance.new("TextLabel")
    entry.Name = name
    entry.Position = pos
    entry.Size = size
    entry.BackgroundTransparency = 1
    entry.Font = Enum.Font.GothamBold
    entry.TextSize = textSize
    entry.TextColor3 = color or COLOR.bone
    entry.TextXAlignment = Enum.TextXAlignment.Center
    entry.TextYAlignment = Enum.TextYAlignment.Center
    entry.TextTruncate = Enum.TextTruncate.AtEnd
    entry.Text = ""
    entry.Visible = false
    entry.Parent = content
    return entry
end

local kicker = label("Kicker", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 16), 11, COLOR.amber)
local title = label("PodiumTitle", UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 36), 28, COLOR.bone)
local subtitle = label("PodiumSubtitle", UDim2.fromOffset(0, 64), UDim2.new(1, 0, 0, 20), 12, COLOR.muted)
local rule = Instance.new("Frame")
rule.Name = "PodiumRule"
rule.AnchorPoint = Vector2.new(0.5, 0)
rule.Position = UDim2.new(0.5, 0, 0, 94)
rule.Size = UDim2.fromOffset(360, 1)
rule.BackgroundColor3 = Color3.fromRGB(209, 151, 81)
rule.BackgroundTransparency = 0.35
rule.BorderSizePixel = 0
rule.Visible = false
rule.Parent = content

-- Column 1 is the winner in the centre; 2 and 3 flank it, like a real podium.
local COLUMN_OFFSETS = { 0, -195, 195 }
local columns = {}
for index = 1, 3 do
    local frame = Instance.new("Frame")
    frame.Name = "Place" .. index
    frame.AnchorPoint = Vector2.new(0.5, 1)
    frame.Position = UDim2.new(0.5, COLUMN_OFFSETS[index], 1, 0)
    frame.Size = UDim2.fromOffset(180, 280)
    frame.BackgroundTransparency = 1
    frame.Visible = false
    frame.Parent = content

    local name = label("Name", UDim2.new(0, 0, 1, -200), UDim2.new(1, 0, 0, 22), 14, COLOR.bone)
    name.Parent = frame
    local kills = label("Kills", UDim2.new(0, 0, 1, -176), UDim2.new(1, 0, 0, 16), 11, COLOR.muted)
    kills.Parent = frame
    local badge = label("YouBadge", UDim2.new(0.5, -29, 1, -158), UDim2.fromOffset(58, 16), 9, COLOR.green)
    badge.Parent = frame

    local bar = Instance.new("Frame")
    bar.Name = "Bar"
    bar.AnchorPoint = Vector2.new(0.5, 1)
    bar.Position = UDim2.new(0.5, 0, 1, 0)
    bar.Size = UDim2.fromOffset(168, 150)
    bar.BackgroundColor3 = COLOR.amber
    bar.BorderSizePixel = 0
    bar.Visible = false
    bar.Parent = frame
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = bar
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(24, 30, 29)
    stroke.Thickness = 2
    stroke.Transparency = 0.45
    stroke.Parent = bar

    local place = label("Place", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 34), 24, COLOR.backdrop)
    place.Parent = bar

    columns[index] = {
        frame = frame,
        name = name,
        kills = kills,
        badge = badge,
        bar = bar,
        stroke = stroke,
        place = place,
        basePosition = UDim2.new(0.5, COLUMN_OFFSETS[index], 1, 0),
    }
end

local activeTweens = {}
local token = 0
local lastSignature = nil

local function cancelTweens()
    for _, tween in ipairs(activeTweens) do tween:Cancel() end
    table.clear(activeTweens)
end

local function tween(instance, properties, seconds)
    local tweenInstance = TweenService:Create(instance,
        TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
    table.insert(activeTweens, tweenInstance)
    tweenInstance:Play()
    return tweenInstance
end

local function decodeSnapshot()
    local raw = Workspace:GetAttribute("IronYardFinalStandings")
    if type(raw) ~= "string" or raw == "" then return nil end
    local ok, parsed = pcall(HttpService.JSONDecode, HttpService, raw)
    return ok and type(parsed) == "table" and parsed or nil
end

local function setInteractivesVisible(visible)
    kicker.Visible = visible
    title.Visible = visible
    subtitle.Visible = visible
    rule.Visible = visible
    for _, column in ipairs(columns) do
        column.frame.Visible = visible and column.frame.Visible
    end
end

local function hideNow()
    token += 1
    cancelTweens()
    backdrop.Visible = false
    backdrop.BackgroundTransparency = 1
    content.Visible = false
    setInteractivesVisible(false)
    for _, column in ipairs(columns) do
        column.frame.Visible = false
        column.frame.Position = column.basePosition
        column.bar.Visible = false
    end
    playerGui:SetAttribute("IronYardPodiumActive", false)
end

local function applyColumn(column, entry)
    if not entry then
        column.frame.Visible = false
        return
    end
    column.frame.Visible = true
    column.bar.Visible = true
    column.bar.Size = UDim2.fromOffset(168, entry.height)
    column.bar.BackgroundColor3 = Color3.fromRGB(table.unpack(entry.accent))
    column.name.Position = UDim2.new(0, 0, 1, -entry.height - 48)
    column.kills.Position = UDim2.new(0, 0, 1, -entry.height - 25)
    column.badge.Position = UDim2.new(0.5, -29, 1, -entry.height - 78)
    column.name.Text = entry.name
    column.name.TextColor3 = entry.own and COLOR.green
        or (entry.bot and COLOR.muted or COLOR.bone)
    column.name.Visible = true
    column.kills.Text = entry.kills .. (entry.kills == 1 and " ELIM" or " ELIMS")
    column.kills.TextColor3 = entry.bot and COLOR.muted or COLOR.bone
    column.kills.Visible = true
    column.badge.Text = "YOU"
    column.badge.Visible = entry.own
    column.place.Text = tostring(entry.place)
    column.stroke.Color = entry.own and COLOR.green or Color3.fromRGB(24, 30, 29)
    column.stroke.Transparency = entry.own and 0.15 or 0.45
end

local function dismiss(showToken)
    if showToken ~= token then return end
    cancelTweens()
    local fade = tween(backdrop, { BackgroundTransparency = 1 }, 0.35)
    for _, column in ipairs(columns) do
        if column.frame.Visible then
            tween(column.name, { TextTransparency = 1 }, 0.35)
            tween(column.kills, { TextTransparency = 1 }, 0.35)
            tween(column.badge, { TextTransparency = 1 }, 0.35)
            tween(column.place, { TextTransparency = 1 }, 0.35)
        end
    end
    tween(kicker, { TextTransparency = 1 }, 0.35)
    tween(title, { TextTransparency = 1 }, 0.35)
    tween(subtitle, { TextTransparency = 1 }, 0.35)
    fade.Completed:Wait()
    if showToken ~= token then return end
    hideNow()
end

local function present()
    local phase = Workspace:GetAttribute("NeonMatchPhase")
    local practice = PracticeMode.active(player)
    local mode = Workspace:GetAttribute("IronYardMatchMode") or "FFA"
    local round = Workspace:GetAttribute("NeonMatchRound") or 0
    local snapshot = decodeSnapshot()
    local decoded = snapshot and snapshot.standings or nil
    local entries = PodiumPolicy.entries(decoded, player.UserId)
    if practice or not PodiumPolicy.shouldShow(phase, practice, mode, #entries) then
        if phase ~= "RESULTS" or practice or mode == "DUEL" then
            lastSignature = nil
        end
        if backdrop.Visible then
            hideNow()
        else
            playerGui:SetAttribute("IronYardPodiumActive", false)
        end
        return
    end

    local signature = tostring(round) .. "|" .. tostring(snapshot and snapshot.winner or "")
        .. "|" .. tostring(#entries) .. "|" .. tostring(entries[1] and entries[1].name or "")
    if signature == lastSignature then return end
    lastSignature = signature

    token += 1
    local current = token
    cancelTweens()
    playerGui:SetAttribute("IronYardPodiumActive", true)

    kicker.Text = "ROUND " .. tostring(round) .. "  /  MATCH COMPLETE"
    title.Text = entries[1] and entries[1].own and "VICTORY" or "TOP OPERATORS"
    subtitle.Text = "FREIGHT TERMINAL  /  FFA"
    kicker.TextTransparency = 0
    title.TextTransparency = 0
    subtitle.TextTransparency = 0
    kicker.Visible = true
    title.Visible = true
    subtitle.Visible = true
    rule.Visible = true

    for index, column in ipairs(columns) do
        local entry = entries[index]
        applyColumn(column, entry)
        if entry then
            column.name.TextTransparency = 0
            column.kills.TextTransparency = 0
            column.badge.TextTransparency = 0
            column.place.TextTransparency = 0
        end
    end

    backdrop.Visible = true
    backdrop.BackgroundTransparency = 1
    content.Visible = true
    local reduced = GuiService.ReducedMotionEnabled
    local openSeconds = reduced and 0.01 or 0.28
    tween(backdrop, { BackgroundTransparency = 0.18 }, openSeconds)
    for index, column in ipairs(columns) do
        if column.frame.Visible then
            column.frame.Position = UDim2.new(0.5, COLUMN_OFFSETS[index], 1, reduced and 0 or 46)
            tween(column.frame, { Position = column.basePosition }, reduced and 0.01 or 0.45)
        end
    end

    task.delay(PodiumPolicy.DURATION, function()
        dismiss(current)
    end)
end

local connection = Workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(present)
local snapshotConnection =
    Workspace:GetAttributeChangedSignal("IronYardFinalStandings"):Connect(present)
local modeConnection =
    Workspace:GetAttributeChangedSignal("IronYardMatchMode"):Connect(present)
local practiceConnection =
    player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(present)

local cameraConnection = nil
local function updateScale()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    contentScale.Scale = HudFit.podium(viewport.X, viewport.Y)
end
local function reconnectCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end
    updateScale()
end
local currentCameraConnection =
    Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(reconnectCamera)
reconnectCamera()

script.Destroying:Connect(function()
    connection:Disconnect()
    snapshotConnection:Disconnect()
    modeConnection:Disconnect()
    practiceConnection:Disconnect()
    currentCameraConnection:Disconnect()
    if cameraConnection then cameraConnection:Disconnect() end
    playerGui:SetAttribute("IronYardPodiumActive", false)
    gui:Destroy()
end)

present()
