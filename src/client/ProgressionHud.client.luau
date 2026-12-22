-- IRON YARD / unobtrusive lifetime-rank presentation.
-- Only replicated server attributes are read; no client stat mutations.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Objectives = require(Shared:WaitForChild("SessionObjectives"))
local OperatorFinishes = require(Shared:WaitForChild("OperatorFinishes"))
local CareerReadout = require(Shared:WaitForChild("CareerReadout"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("IronYardProgression")
if existing then existing:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "IronYardProgression"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 15
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Career"
panel.Size = UDim2.fromOffset(205, 110)
panel.Position = UDim2.fromOffset(12, 291)
panel.BackgroundColor3 = Color3.fromRGB(37, 43, 43)
panel.BackgroundTransparency = 0.10
panel.BorderSizePixel = 0
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 7)
corner.Parent = panel
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(78, 86, 81)
stroke.Thickness = 1
stroke.Transparency = 0.25
stroke.Parent = panel

local scale = Instance.new("UIScale")
scale.Parent = panel

local function label(name, offset, size, fontSize, color)
    local text = Instance.new("TextLabel")
    text.Name = name
    text.Position = offset
    text.Size = size
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.GothamBold
    text.TextSize = fontSize
    text.TextTruncate = Enum.TextTruncate.AtEnd
    text.TextColor3 = color
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.Text = ""
    text.Parent = panel
    return text
end

local title = label("Rank", UDim2.fromOffset(10, 5), UDim2.fromOffset(185, 20),
    12, Color3.fromRGB(231, 209, 162))
local details = label("Stats", UDim2.fromOffset(10, 27), UDim2.fromOffset(185, 19),
    10, Color3.fromRGB(233, 231, 217))
local statusLabel = label("Status", UDim2.fromOffset(10, 48), UDim2.fromOffset(185, 13),
    9, Color3.fromRGB(173, 182, 170))

local finishLabel = label("CareerFinish", UDim2.fromOffset(10, 63),
    UDim2.fromOffset(185, 15), 10, Color3.fromRGB(230, 199, 144))
local nextFinishLabel = label("NextCareerFinish", UDim2.fromOffset(10, 78),
    UDim2.fromOffset(185, 15), 10, Color3.fromRGB(233, 231, 217))

local track = Instance.new("Frame")
track.Name = "RankXPTrack"
track.Position = UDim2.fromOffset(10, 97)
track.Size = UDim2.fromOffset(185, 6)
track.BorderSizePixel = 0
track.BackgroundColor3 = Color3.fromRGB(68, 75, 69)
track.Parent = panel
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = track
local fill = Instance.new("Frame")
fill.Name = "RankXPFill"
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
fill.BackgroundColor3 = Color3.fromRGB(219, 176, 95)
fill.Parent = track
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local function safeCount(attribute)
    local value = player:GetAttribute(attribute)
    return CareerReadout.count(value)
end

local TouchLayout = require(Shared:WaitForChild("TouchLayout"))
local function update()
    local status = player:GetAttribute("IronYardProgressStatus") or "LOADING"
    local xp = safeCount("IronYardLifetimeXP")
    local savedXP = safeCount("IronYardSavedXP")
    local level = math.max(1, safeCount("IronYardProgressLevel"))
    local kills = safeCount("IronYardLifetimeEliminations")
    local wins = safeCount("IronYardLifetimeVictories")
    local finish = OperatorFinishes.equipped(level, player:GetAttribute("IronYardFinishPreference"),
        player:GetAttribute(Objectives.UNLOCKED_ATTRIBUTE))
    local nextFinish = OperatorFinishes.nextUnlock(level)
    finishLabel.Text = "EQUIPPED  /  " .. finish.name
    finishLabel.TextColor3 = Color3.fromRGB(
        finish.accent[1], finish.accent[2], finish.accent[3])
    nextFinishLabel.Text = CareerReadout.finishGoal(status, xp, nextFinish)
    local rankInfo = CareerReadout.rank(xp, level)
    fill.Size = UDim2.fromScale(rankInfo.fraction, 1)

    title.Text = string.format("RANK %d    |    %d XP", level, xp)
    if level < 1000 then
        details.Text = string.format("%d KILLS   /   %d WINS", kills, wins)
    else
        details.Text = string.format("%d KILLS   /   %d WINS   /   MAX RANK", kills, wins)
    end
    local saveInfo = CareerReadout.save(status, xp, savedXP)
    statusLabel.Text = saveInfo.label
    statusLabel.TextColor3 = saveInfo.tone == "saved"
        and Color3.fromRGB(142, 201, 147)
        or (saveInfo.tone == "pending" and Color3.fromRGB(229, 190, 112)
            or Color3.fromRGB(244, 154, 104))
    local phase = Workspace:GetAttribute("NeonMatchPhase")
    local compact = UserInputService.TouchEnabled and phase == "LIVE"
    panel.Size = UDim2.fromOffset(205, compact and 27 or 110)
    details.Visible = not compact
    statusLabel.Visible = not compact
    finishLabel.Visible = not compact
    local showGoal = compact and nextFinish ~= nil and saveInfo.tone == "saved"
    nextFinishLabel.Visible = not compact or showGoal
    nextFinishLabel.Position = UDim2.fromOffset(10, compact and 24 or 78)
    if showGoal then panel.Size = UDim2.fromOffset(205, 42) end
    track.Visible = not compact
    local objective = Objectives.decode(player:GetAttribute(Objectives.ATTRIBUTE))
    local goalCount = objective and string.format("  ·  OBJ %d/3", Objectives.completed(objective)) or ""
    if compact then
        title.Text = string.format("RANK %d  |  %s%s", level, saveInfo.compact, goalCount)
    else
        details.Text ..= goalCount
    end
    local room = true
    if UserInputService.TouchEnabled then
        local lane = TouchLayout.readouts(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
        room = lane.career and (compact or gui.AbsoluteSize.Y >= 370)
        panel.Position = UDim2.fromOffset(lane.x, lane.y)
        scale.Scale = lane.scale
    end
    panel.Visible = room and phase ~= "RESULTS"
        and playerGui:GetAttribute("IronYardBriefingOpen") ~= true
end

local function layout()
    if UserInputService.TouchEnabled then update() return end
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local factor = math.clamp(math.min(viewport.X / 1000, viewport.Y / 600), 0.73, 1)
    scale.Scale = factor
    -- Upper left is outside the Roblox virtual joystick's lower-left zone.
    panel.Position = UDim2.fromOffset(12,
        math.floor(math.clamp(viewport.Y * 0.16, 84, 128)))
end

local cameraConnection
local function connectCamera()
    if cameraConnection then cameraConnection:Disconnect() end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
    end
    layout()
end

for _, name in ipairs({
    "IronYardProgressStatus", "IronYardLifetimeXP", "IronYardSavedXP", "IronYardLifetimeEliminations",
    "IronYardLifetimeVictories", "IronYardProgressLevel", "IronYardFinishPreference",
    Objectives.ATTRIBUTE, Objectives.UNLOCKED_ATTRIBUTE,
}) do
    player:GetAttributeChangedSignal(name):Connect(update)
end
playerGui:GetAttributeChangedSignal("IronYardBriefingOpen"):Connect(update)
Workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(update)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(connectCamera)
connectCamera()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
update()
