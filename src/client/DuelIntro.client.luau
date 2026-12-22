-- IRON YARD: short versus intro during duel preparation.
-- Names, scores and participants come from server attributes already replicated
-- for the match HUD. This screen never writes or sends gameplay state.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))
local DuelIntroPolicy = require(Shared:WaitForChild("DuelIntroPolicy"))
local MatchLanguage = require(Shared:WaitForChild("MatchLanguage"))
local DuelSpawnPlan = require(Shared:WaitForChild("DuelSpawnPlan"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local function L(key) return MatchLanguage.text(player, key) end

local gui = Instance.new("ScreenGui")
gui.Name = "IronYardDuelIntro"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 29
gui.Parent = playerGui

local COLOR = {
    backdrop = Color3.fromRGB(9, 13, 13),
    bone = Color3.fromRGB(246, 241, 226),
    muted = Color3.fromRGB(166, 176, 168),
    amber = Color3.fromRGB(233, 185, 104),
    green = Color3.fromRGB(139, 205, 155),
    slate = Color3.fromRGB(54, 66, 63),
    red = Color3.fromRGB(224, 126, 112),
}

local backdrop = Instance.new("Frame")
backdrop.Name = "VersusBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = COLOR.backdrop
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.Visible = false
backdrop.Active = false
backdrop.Parent = gui

local content = Instance.new("Frame")
content.Name = "VersusContent"
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.48)
content.Size = UDim2.fromOffset(760, 300)
content.BackgroundTransparency = 1
content.Active = false
content.Visible = false
content.Parent = gui
local contentScale = Instance.new("UIScale")
contentScale.Parent = content

local function label(name, pos, size, textSize, color, align)
    local entry = Instance.new("TextLabel")
    entry.Name = name
    entry.Position = pos
    entry.Size = size
    entry.BackgroundTransparency = 1
    entry.Font = Enum.Font.GothamBold
    entry.TextSize = textSize
    entry.TextColor3 = color or COLOR.bone
    entry.TextXAlignment = align or Enum.TextXAlignment.Center
    entry.TextYAlignment = Enum.TextYAlignment.Center
    entry.TextTruncate = Enum.TextTruncate.AtEnd
    entry.Text = ""
    entry.Visible = false
    entry.Parent = content
    return entry
end

local kicker = label("Kicker", UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, 16), 11, COLOR.amber)
local title = label("VersusTitle", UDim2.fromOffset(0, 22), UDim2.new(1, 0, 0, 32), 24, COLOR.bone)
local subtitle = label("VersusSubtitle", UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 18), 12, COLOR.muted)

local rule = Instance.new("Frame")
rule.Name = "VersusRule"
rule.AnchorPoint = Vector2.new(0.5, 0)
rule.Position = UDim2.new(0.5, 0, 0, 84)
rule.Size = UDim2.fromOffset(420, 1)
rule.BackgroundColor3 = Color3.fromRGB(209, 151, 81)
rule.BackgroundTransparency = 0.35
rule.BorderSizePixel = 0
rule.Visible = false
rule.Parent = content

local leftPanel = Instance.new("Frame")
leftPanel.Name = "TeamA"
leftPanel.AnchorPoint = Vector2.new(0, 0.5)
leftPanel.Position = UDim2.new(0, 0, 0.5, 28)
leftPanel.Size = UDim2.fromOffset(286, 92)
leftPanel.BackgroundTransparency = 1
leftPanel.Visible = false
leftPanel.Parent = content

local rightPanel = Instance.new("Frame")
rightPanel.Name = "TeamB"
rightPanel.AnchorPoint = Vector2.new(1, 0.5)
rightPanel.Position = UDim2.new(1, 0, 0.5, 28)
rightPanel.Size = UDim2.fromOffset(286, 92)
rightPanel.BackgroundTransparency = 1
rightPanel.Visible = false
rightPanel.Parent = content

local vsLabel = label("Versus", UDim2.new(0.5, -48, 0.5, -18), UDim2.fromOffset(96, 64), 38, COLOR.amber)
local matchPoint = label("MatchPoint", UDim2.new(0.5, -70, 1, -46), UDim2.fromOffset(140, 18), 11, COLOR.red)
local score = label("VersusScore", UDim2.new(0.5, -90, 1, -24), UDim2.fromOffset(180, 22), 16, COLOR.bone)

local function teamTexts(panel)
    local name = label("Name", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 46), 22, COLOR.bone)
    local role = label("Role", UDim2.fromOffset(0, 48), UDim2.new(1, 0, 0, 20), 11, COLOR.muted)
    name.Parent = panel
    role.Parent = panel
    return name, role
end

local leftName, leftRole = teamTexts(leftPanel)
local rightName, rightRole = teamTexts(rightPanel)

local activeTweens = {}
local token = 0
local lastSignature = nil

local function cancelTweens()
    for _, tween in ipairs(activeTweens) do tween:Cancel() end
    table.clear(activeTweens)
end

local function tween(instance, properties, seconds)
    local animation = TweenService:Create(instance,
        TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
    table.insert(activeTweens, animation)
    animation:Play()
    return animation
end

local function hideNow()
    token += 1
    cancelTweens()
    backdrop.Visible = false
    backdrop.BackgroundTransparency = 1
    content.Visible = false
    for _, item in ipairs({ kicker, title, subtitle, vsLabel, matchPoint, score,
        leftName, leftRole, rightName, rightRole }) do
        item.Visible = false
        item.TextTransparency = 0
    end
    rule.Visible = false
    leftPanel.Visible = false
    rightPanel.Visible = false
    leftPanel.Position = UDim2.new(0, 0, 0.5, 28)
    rightPanel.Position = UDim2.new(1, 0, 0.5, 28)
end

local function playerName(id, fallback)
    local target = type(id) == "number" and Players:GetPlayerByUserId(id) or nil
    return DuelIntroPolicy.cleanName(target and target.DisplayName or nil, fallback)
end

local function teamLabel(primaryId, secondaryId, fallback)
    local primary = playerName(primaryId, fallback)
    local secondary = type(secondaryId) == "number" and secondaryId ~= 0
        and playerName(secondaryId, "") or nil
    if secondary == "" then secondary = nil end
    return DuelIntroPolicy.teamLabel(primary, secondary)
end

local function signatureFor(phase, bout, aId, bId, a2, b2, scoreA, scoreB)
    return table.concat({ tostring(phase), tostring(bout), tostring(aId), tostring(bId),
        tostring(a2), tostring(b2), tostring(scoreA), tostring(scoreB) }, "|")
end

local function dismiss(current)
    if current ~= token then return end
    cancelTweens()
    local fade = tween(backdrop, { BackgroundTransparency = 1 }, 0.3)
    for _, item in ipairs({ kicker, title, subtitle, vsLabel, matchPoint, score,
        leftName, leftRole, rightName, rightRole }) do
        if item.Visible then tween(item, { TextTransparency = 1 }, 0.3) end
    end
    fade.Completed:Wait()
    if current == token then hideNow() end
end

local function present()
    local phase = Workspace:GetAttribute("NeonMatchPhase")
    local mode = Workspace:GetAttribute("IronYardMatchMode")
    local settingsOpen = playerGui:GetAttribute("IronYardSettingsOpen") == true
    local menuOpen = GuiService.MenuIsOpen or settingsOpen or playerGui:GetAttribute("IronYardHub") == true
    local practice = PracticeMode.active(player)
    local aId = Workspace:GetAttribute("IronYardDuelPlayerA")
    local bId = Workspace:GetAttribute("IronYardDuelPlayerB")
    local bout = Workspace:GetAttribute("IronYardDuelBout") or 0
    if not DuelIntroPolicy.shouldShow(phase, mode, practice, menuOpen, aId, bId, bout) then
        if content.Visible then hideNow() end
        if phase ~= "DUEL_PREP" then lastSignature = nil end
        return
    end

    local a2 = Workspace:GetAttribute("IronYardDuelPlayerA2")
    local b2 = Workspace:GetAttribute("IronYardDuelPlayerB2")
    local teamSize = Workspace:GetAttribute("IronYardDuelSize") or 2
    local scoreA = Workspace:GetAttribute("IronYardDuelScoreA") or 0
    local scoreB = Workspace:GetAttribute("IronYardDuelScoreB") or 0
    local limit = 5
    local arena = DuelSpawnPlan.arenaLabel(Workspace:GetAttribute("IronYardDuelArena"))
    local signature = signatureFor(phase, bout, aId, bId, a2, b2, scoreA, scoreB)
    if signature == lastSignature then return end
    lastSignature = signature

    token += 1
    local current = token
    cancelTweens()

    kicker.Text = L("DUEL  /  PREPARE")
    title.Text = teamSize == 4 and L("2V2 DUEL") or L("1V1 DUEL")
    subtitle.Text = DuelIntroPolicy.subtitle(teamSize, bout, limit, L)
        .. (arena and ("  /  " .. arena) or "")
    leftName.Text = teamLabel(aId, a2, "OPERATOR A")
    rightName.Text = teamLabel(bId, b2, "OPERATOR B")
    leftRole.Text = L("TEAM A")
    rightRole.Text = L("TEAM B")
    score.Text = DuelIntroPolicy.scoreLabel(scoreA, scoreB)
    matchPoint.Text = L("MATCH POINT")
    matchPoint.Visible = DuelIntroPolicy.matchPoint(scoreA, scoreB, limit)

    kicker.Visible = true
    title.Visible = true
    subtitle.Visible = true
    rule.Visible = true
    vsLabel.Visible = true
    score.Visible = true
    leftPanel.Visible = true
    rightPanel.Visible = true
    leftName.Visible = true
    leftRole.Visible = true
    rightName.Visible = true
    rightRole.Visible = true

    backdrop.Visible = true
    backdrop.BackgroundTransparency = 1
    content.Visible = true
    local reduced = GuiService.ReducedMotionEnabled
    local openSeconds = reduced and 0.01 or 0.24
    tween(backdrop, { BackgroundTransparency = 0.32 }, openSeconds)
    local leftBase = UDim2.new(0, 0, 0.5, 28)
    local rightBase = UDim2.new(1, 0, 0.5, 28)
    leftPanel.Position = UDim2.new(0, reduced and 0 or -70, 0.5, 28)
    rightPanel.Position = UDim2.new(1, reduced and 0 or 70, 0.5, 28)
    tween(leftPanel, { Position = leftBase }, reduced and 0.01 or 0.38)
    tween(rightPanel, { Position = rightBase }, reduced and 0.01 or 0.38)
    if not reduced then
        vsLabel.TextTransparency = 0.6
        tween(vsLabel, { TextTransparency = 0 }, 0.4)
    end

    local seconds = Workspace:GetAttribute("NeonMatchTimeLeft") or 3
    seconds = tonumber(seconds) or 3
    if seconds ~= seconds or math.abs(seconds) == math.huge then seconds = 3 end
    local duration = math.min(DuelIntroPolicy.DURATION, math.max(0.6, seconds - 0.2))
    task.delay(duration, function()
        dismiss(current)
    end)
end

local connections = {}
local function connect(signal, callback)
    table.insert(connections, signal:Connect(callback))
end

for _, attribute in ipairs({
    "NeonMatchPhase", "NeonMatchTimeLeft", "IronYardMatchMode",
    "IronYardDuelPlayerA", "IronYardDuelPlayerB",
    "IronYardDuelPlayerA2", "IronYardDuelPlayerB2",
    "IronYardDuelScoreA", "IronYardDuelScoreB", "IronYardDuelBout",
    "IronYardDuelSize", "IronYardDuelArena",
}) do
    connect(Workspace:GetAttributeChangedSignal(attribute), present)
end
connect(playerGui:GetAttributeChangedSignal("IronYardSettingsOpen"), present)
connect(player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE), present)
connect(playerGui:GetAttributeChangedSignal("IronYardHub"), present)
connect(GuiService.MenuOpened, present)
connect(GuiService.MenuClosed, present)

local cameraConnection = nil
local function updateScale()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    contentScale.Scale = math.clamp(math.min(viewport.X / 800, viewport.Y / 340), 0.5, 1)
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
    cancelTweens()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    currentCameraConnection:Disconnect()
    if cameraConnection then cameraConnection:Disconnect() end
    gui:Destroy()
end)

present()
