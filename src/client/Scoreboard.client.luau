-- IRON YARD: full match scoreboard, hold TAB / ButtonSelect or tap SCORE.
-- Read-only client display. Every value comes from the server-published
-- IronYardRoster attribute; clients never send scores or create a remote.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))
local ScoreboardPolicy = require(Shared:WaitForChild("ScoreboardPolicy"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "IronYardScoreboard"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 31
gui.Parent = playerGui

local COLOR = {
    background = Color3.fromRGB(24, 30, 30),
    row = Color3.fromRGB(42, 52, 51),
    slate = Color3.fromRGB(72, 84, 80),
    bone = Color3.fromRGB(243, 239, 226),
    muted = Color3.fromRGB(160, 169, 161),
    amber = Color3.fromRGB(233, 185, 104),
    green = Color3.fromRGB(139, 205, 155),
    bot = Color3.fromRGB(132, 142, 136),
}

local PANEL_WIDTH = 520
local PANEL_HEIGHT = 320
local ROWS_TOP = 80
local ROW_HEIGHT = 11

local function label(parent, name, position, size, textSize, color, align)
    local entry = Instance.new("TextLabel")
    entry.Name = name
    entry.Position = position
    entry.Size = size
    entry.BackgroundTransparency = 1
    entry.Font = Enum.Font.GothamBold
    entry.TextSize = textSize
    entry.TextColor3 = color or COLOR.bone
    entry.TextXAlignment = align or Enum.TextXAlignment.Left
    entry.TextYAlignment = Enum.TextYAlignment.Center
    entry.TextTruncate = Enum.TextTruncate.AtEnd
    entry.Text = ""
    entry.Parent = parent
    return entry
end

local panel = Instance.new("Frame")
panel.Name = "MatchScoreboard"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
panel.BackgroundColor3 = COLOR.background
panel.BackgroundTransparency = 0.06
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 10)
panelCorner.Parent = panel
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLOR.slate
panelStroke.Thickness = 1
panelStroke.Transparency = 0.2
panelStroke.Parent = panel

local title = label(panel, "Title", UDim2.fromOffset(14, 8),
    UDim2.new(1, -28, 0, 25), 18, COLOR.amber)
title.Text = "MATCH SCOREBOARD"
local subtitle = label(panel, "Subtitle", UDim2.fromOffset(14, 34),
    UDim2.new(1, -28, 0, 17), 11, COLOR.bone)
local rule = Instance.new("Frame")
rule.Name = "Rule"
rule.Position = UDim2.fromOffset(14, 72)
rule.Size = UDim2.new(1, -28, 0, 1)
rule.BackgroundColor3 = COLOR.slate
rule.BackgroundTransparency = 0.25
rule.BorderSizePixel = 0
rule.Parent = panel

label(panel, "RankHeader", UDim2.fromOffset(16, 55),
    UDim2.fromOffset(44, 15), 9, COLOR.muted).Text = "RANK"
label(panel, "OperatorHeader", UDim2.fromOffset(64, 55),
    UDim2.fromOffset(300, 15), 9, COLOR.muted).Text = "OPERATOR"
label(panel, "ElimsHeader", UDim2.fromOffset(372, 55),
    UDim2.fromOffset(64, 15), 9, COLOR.muted, Enum.TextXAlignment.Right).Text = "ELIMS"
label(panel, "DeathsHeader", UDim2.fromOffset(444, 55),
    UDim2.fromOffset(60, 15), 9, COLOR.muted, Enum.TextXAlignment.Right).Text = "DEATHS"

-- All 20 rows are created once. Attribute refreshes only mutate text,
-- colours and visibility, never instance trees.
local rowWidgets = {}
for index = 1, ScoreboardPolicy.MAX_ROWS do
    local row = Instance.new("Frame")
    row.Name = "Row" .. index
    row.Position = UDim2.fromOffset(14, ROWS_TOP + (index - 1) * ROW_HEIGHT)
    row.Size = UDim2.new(1, -28, 0, ROW_HEIGHT)
    row.BackgroundColor3 = COLOR.row
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Visible = false
    row.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 3)
    corner.Parent = row

    local rank = label(row, "Rank", UDim2.fromOffset(2, 0),
        UDim2.fromOffset(44, ROW_HEIGHT), 10, COLOR.muted)
    local operator = label(row, "Operator", UDim2.fromOffset(50, 0),
        UDim2.fromOffset(300, ROW_HEIGHT), 10, COLOR.bone)
    operator.Font = Enum.Font.GothamMedium
    local kills = label(row, "Elims", UDim2.fromOffset(358, 0),
        UDim2.fromOffset(64, ROW_HEIGHT), 10, COLOR.bone, Enum.TextXAlignment.Right)
    local deaths = label(row, "Deaths", UDim2.fromOffset(430, 0),
        UDim2.fromOffset(60, ROW_HEIGHT), 10, COLOR.muted, Enum.TextXAlignment.Right)
    rowWidgets[index] = {
        frame = row,
        rank = rank,
        name = operator,
        kills = kills,
        deaths = deaths,
    }
end

local emptyState = label(panel, "Empty", UDim2.fromOffset(14, 140),
    UDim2.new(1, -28, 0, 24), 12, COLOR.muted, Enum.TextXAlignment.Center)
emptyState.Text = "WAITING FOR SCORE DATA"
emptyState.Visible = false

-- Touch entry point: a compact button just below the 80px MatchHud banner
-- (banner bottom = 8 + 80). The original y=70 brief would sit under the
-- banner and hide the label; 92 keeps it in the free top safe lane.
local touchButton = Instance.new("TextButton")
touchButton.Name = "ScoreButton"
touchButton.AnchorPoint = Vector2.new(0.5, 0)
touchButton.Position = UDim2.new(0.5, 0, 0, 92)
touchButton.Size = UDim2.fromOffset(64, 24)
touchButton.BackgroundColor3 = Color3.fromRGB(44, 54, 53)
touchButton.BackgroundTransparency = 0.12
touchButton.TextColor3 = COLOR.amber
touchButton.Font = Enum.Font.GothamBold
touchButton.TextSize = 10
touchButton.Text = "SCORE"
touchButton.BorderSizePixel = 0
touchButton.AutoButtonColor = false
touchButton.Selectable = false
touchButton.Visible = false
touchButton.Parent = gui
local touchCorner = Instance.new("UICorner")
touchCorner.CornerRadius = UDim.new(0, 5)
touchCorner.Parent = touchButton
local touchStroke = Instance.new("UIStroke")
touchStroke.Color = COLOR.slate
touchStroke.Thickness = 1
touchStroke.Transparency = 0.25
touchStroke.Parent = touchButton

local heldTab = false
local heldSelect = false
local touchOpen = false
local rosterDirty = true
local viewportWidth = 0

local function baseVisible()
    return not GuiService.MenuIsOpen and ScoreboardPolicy.visible(
        Workspace:GetAttribute("NeonMatchPhase"),
        playerGui:GetAttribute("IronYardBriefingOpen") == true,
        PracticeMode.active(player),
        playerGui:GetAttribute("IronYardSettingsOpen") == true
    )
end

local function clockText(value)
    local seconds = tonumber(value)
    if type(seconds) ~= "number" or seconds ~= seconds or seconds < 0
        or seconds == math.huge then
        seconds = 0
    end
    seconds = math.floor(seconds)
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function updateHeader()
    local matchMode = Workspace:GetAttribute("IronYardMatchMode") or "FFA"
    local teamSize = Workspace:GetAttribute("IronYardDuelSize")
    local limit = Workspace:GetAttribute("NeonMatchScoreLimit")
    subtitle.Text = string.format("%s  ·  %s  ·  %s",
        ScoreboardPolicy.modeLabel(matchMode, teamSize),
        ScoreboardPolicy.limitLabel(matchMode, limit),
        clockText(Workspace:GetAttribute("NeonMatchTimeLeft")))
end

local function decodeRoster()
    local raw = Workspace:GetAttribute("IronYardRoster")
    if type(raw) ~= "string" then return nil end
    local ok, parsed = pcall(HttpService.JSONDecode, HttpService, raw)
    if ok then return parsed end
    return nil
end

local function renderRows()
    local data = ScoreboardPolicy.rows(decodeRoster(), player.UserId)
    rosterDirty = false
    for index, widget in ipairs(rowWidgets) do
        local entry = data[index]
        if entry then
            local name = entry.name
            if entry.bot and not name:match("^%[BOT%]") then name = "[BOT] " .. name end
            widget.rank.Text = tostring(entry.rank)
            widget.name.Text = name
            widget.kills.Text = tostring(entry.kills)
            widget.deaths.Text = tostring(entry.deaths)
            local accent = entry.rank <= 3
            widget.rank.TextColor3 = entry.own and COLOR.green
                or (accent and COLOR.amber or COLOR.muted)
            widget.name.TextColor3 = entry.own and COLOR.green
                or (entry.bot and COLOR.bot or (accent and COLOR.amber or COLOR.bone))
            widget.kills.TextColor3 = entry.own and COLOR.green
                or (entry.bot and COLOR.bot or COLOR.bone)
            widget.deaths.TextColor3 = entry.own and COLOR.green or COLOR.muted
            widget.frame.BackgroundTransparency = entry.own and 0.28 or 1
            widget.frame.Visible = true
        else
            widget.frame.Visible = false
        end
    end
    emptyState.Visible = #data == 0
end

local function updateTouchButton(active)
    local show = UserInputService.TouchEnabled and active
        and viewportWidth >= 480 and not GuiService.MenuIsOpen
    if touchButton.Visible ~= show then touchButton.Visible = show end
end

local function refresh()
    local active = baseVisible()
    if not active then touchOpen = false end
    updateTouchButton(active)
    updateHeader()
    local open = active and (heldTab or heldSelect or touchOpen)
    if open and (rosterDirty or not panel.Visible) then renderRows() end
    if panel.Visible ~= open then panel.Visible = open end
end

local function releaseInputs()
    heldTab = false
    heldSelect = false
    touchOpen = false
    refresh()
end

touchButton.Activated:Connect(function()
    if not touchButton.Visible then return end
    touchOpen = not touchOpen
    refresh()
end)

local connections = {}
local function connect(signal, callback)
    table.insert(connections, signal:Connect(callback))
end

connect(UserInputService.InputBegan, function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Tab then
        if not heldTab then
            heldTab = true
            refresh()
        end
    elseif input.KeyCode == Enum.KeyCode.ButtonSelect then
        if not heldSelect then
            heldSelect = true
            refresh()
        end
    end
end)
connect(UserInputService.InputEnded, function(input)
    if input.KeyCode == Enum.KeyCode.Tab and heldTab then
        heldTab = false
        refresh()
    elseif input.KeyCode == Enum.KeyCode.ButtonSelect and heldSelect then
        heldSelect = false
        refresh()
    end
end)
connect(UserInputService.WindowFocusReleased, releaseInputs)

connect(GuiService.MenuOpened, releaseInputs)
connect(GuiService.MenuClosed, refresh)

for _, attributeName in ipairs({
    "NeonMatchPhase", "NeonMatchTimeLeft", "NeonMatchScoreLimit",
    "IronYardMatchMode", "IronYardDuelSize",
}) do
    connect(Workspace:GetAttributeChangedSignal(attributeName), refresh)
end
connect(Workspace:GetAttributeChangedSignal("IronYardRoster"), function()
    rosterDirty = true
    refresh()
end)
connect(playerGui:GetAttributeChangedSignal("IronYardBriefingOpen"), refresh)
connect(playerGui:GetAttributeChangedSignal("IronYardSettingsOpen"), refresh)
connect(player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE), refresh)

local cameraConnection = nil
local function updateViewport()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    viewportWidth = viewport.X
    panelScale.Scale = math.clamp(math.min(
        (viewport.X - 20) / PANEL_WIDTH,
        (viewport.Y - 20) / PANEL_HEIGHT), 0.5, 1)
    refresh()
end
local function reconnectCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewport)
    end
    updateViewport()
end
connect(Workspace:GetPropertyChangedSignal("CurrentCamera"), reconnectCamera)

script.Destroying:Connect(function()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    if cameraConnection then cameraConnection:Disconnect() end
    gui:Destroy()
end)

reconnectCamera()
refresh()
