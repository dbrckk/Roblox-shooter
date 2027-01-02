-- IRON YARD - competitive match scoreboard.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SurvivalPlan")).ENABLED then return end
local UserInputService = game:GetService("UserInputService")
local remotes = require(ReplicatedStorage:WaitForChild("Shared")
    :WaitForChild("PrecisionNet")).getRemotes(false)
local DuelReadout = require(ReplicatedStorage:WaitForChild("Shared")
    :WaitForChild("DuelReadout"))
local TouchLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TouchLayout"))
local DuelSpawnPlan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DuelSpawnPlan"))
local GamepadCombatPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GamepadCombatPolicy"))
local PracticeMode = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PracticeMode"))
local WeaponConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponConfig"))
local HudFit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HudFit"))
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "NeonStrikeMatchHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 20
local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui

local top = Instance.new("Frame")
top.Name = "MatchPanel"
top.AnchorPoint = Vector2.new(0.5, 0)
top.Position = UDim2.new(0.5, 0, 0, 8)
top.Size = UDim2.new(0.9, 0, 0, 80)
local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(340, 80)
sizeConstraint.Parent = top
top.BackgroundColor3 = Color3.fromRGB(37, 43, 43)
top.BackgroundTransparency = 0.15
top.Parent = gui
local panelScale = Instance.new("UIScale")
panelScale.Parent = top
local function fitScore()
    panelScale.Scale = HudFit.scorePanel(gui.AbsoluteSize.X)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScore)
fitScore()

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = top

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(214, 164, 82)
stroke.Thickness = 1.4
stroke.Transparency = 0.25
stroke.Parent = top

local function label(name, textSize, size, pos, color)
    local t = Instance.new("TextLabel")
    t.Name = name
    t.Size = size
    t.Position = pos
    t.BackgroundTransparency = 1
    t.Font = Enum.Font.GothamBold
    t.TextSize = textSize
    t.TextColor3 = color
    t.TextXAlignment = Enum.TextXAlignment.Center
    t.Text = ""
    t.Parent = top
    return t
end

local HEADER_COLOR = Color3.fromRGB(244, 217, 170)
local ROUND_WON_COLOR = Color3.fromRGB(163, 226, 190)
local ROUND_LOST_COLOR = Color3.fromRGB(247, 179, 163)
local header = label("Status", 16, UDim2.new(1, -12, 0, 28), UDim2.fromOffset(6, 5), HEADER_COLOR)
header.TextTruncate = Enum.TextTruncate.AtEnd
local detail = label("Score", 12, UDim2.new(1, -12, 0, 27), UDim2.fromOffset(6, 34), Color3.fromRGB(248, 248, 241))

detail.TextTruncate = Enum.TextTruncate.AtEnd
local drillNote = label("DrillNote", 11, UDim2.new(1, -12, 0, 15),
    UDim2.fromOffset(6, 61), Color3.fromRGB(244, 217, 170))
drillNote.TextTruncate = Enum.TextTruncate.AtEnd
drillNote.Visible = false

-- Ten reusable, non-interactive score indicators (five wins per side).
-- No RenderStepped loop, network events or creation during match updates.
local duelProgress = Instance.new("Frame")
duelProgress.Name = "DuelProgress"
duelProgress.Position = UDim2.new(0, 12, 1, -15)
duelProgress.Size = UDim2.new(1, -24, 0, 7)
duelProgress.BackgroundTransparency = 1
duelProgress.Visible = false
duelProgress.Parent = top

local myRoundBars, rivalRoundBars = {}, {}
local EMPTY_ROUND = Color3.fromRGB(65, 72, 73)
local MY_ROUND = Color3.fromRGB(231, 182, 97)
local RIVAL_ROUND = Color3.fromRGB(118, 158, 169)
for i = 1, 5 do
    for _, side in ipairs({
        { bars = myRoundBars, startX = 0, active = MY_ROUND },
        { bars = rivalRoundBars, startX = 0.54, active = RIVAL_ROUND },
    }) do
        local bar = Instance.new("Frame")
        bar.Name = (side.bars == myRoundBars and "My" or "Rival") .. "Win" .. i
        bar.Position = UDim2.new(side.startX + (i - 1) * 0.46 / 5, 0, 0, 0)
        bar.Size = UDim2.new(0.46 / 5, -3, 1, 0)
        bar.BackgroundColor3 = EMPTY_ROUND
        bar.BorderSizePixel = 0
        bar.Parent = duelProgress
        local roundCorner = Instance.new("UICorner")
        roundCorner.CornerRadius = UDim.new(1, 0)
        roundCorner.Parent = bar
        table.insert(side.bars, { part = bar, active = side.active })
    end
end

local function updateDuelProgress(mode, phase, myWins, rivalWins)
    local shown = mode == "DUEL" and phase ~= "WAITING"
        and phase ~= "COUNTDOWN" and myWins ~= nil and rivalWins ~= nil
    duelProgress.Visible = shown
    if not shown then return end
    for index, entry in ipairs(myRoundBars) do
        local color = index <= myWins and entry.active or EMPTY_ROUND
        if entry.part.BackgroundColor3 ~= color then entry.part.BackgroundColor3 = color end
    end
    for index, entry in ipairs(rivalRoundBars) do
        local color = index <= rivalWins and entry.active or EMPTY_ROUND
        if entry.part.BackgroundColor3 ~= color then entry.part.BackgroundColor3 = color end
    end
end

local MatchLanguage = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MatchLanguage"))
local function L(text) return MatchLanguage.text(player,text) end

local function duelButton(parent, name, text, size, position)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Text = text
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(55, 65, 61)
    button.TextColor3 = Color3.fromRGB(247, 223, 177)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.BorderSizePixel = 0
    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(0, 8)
    buttonCorner.Parent = button
    button.Parent = parent
    return button
end

local duelToggle = duelButton(gui, "DuelOneVsOne", "DUELS",
    UDim2.fromOffset(100, 38), UDim2.fromOffset(10, 136))
local quickCancel = duelButton(gui, "CancelDuelSearch", "CANCEL",
    UDim2.fromOffset(100, 28), UDim2.fromOffset(10, 178))
quickCancel.Visible = false
if UserInputService.TouchEnabled then
    local rect = TouchLayout.MENU_BUTTONS.Duel
    duelToggle.Size = UDim2.fromOffset(rect.w, rect.h)
    duelToggle.Position = UDim2.fromOffset(rect.x, rect.y)
    local cancelRect = TouchLayout.MENU_BUTTONS.CancelDuelSearch
    quickCancel.Size = UDim2.fromOffset(cancelRect.w, cancelRect.h)
    quickCancel.Position = UDim2.fromOffset(cancelRect.x, cancelRect.y)
    quickCancel.TextSize = 10
end
local drillAction = duelButton(gui, "PracticeDrillAction", "", duelToggle.Size, duelToggle.Position)
drillAction.TextSize = UserInputService.TouchEnabled and 10 or 12
drillAction.Visible = false
drillAction.Selectable = false
-- Use the space reserved for canceling matchmaking outside the range.
local drillModeAction = duelButton(gui, "PracticeDrillModeAction", "", quickCancel.Size, quickCancel.Position)
drillModeAction.TextSize = UserInputService.TouchEnabled and 10 or 11
drillModeAction.Visible = false
drillModeAction.Selectable = false
local menu = Instance.new("Frame")
menu.Name = "DuelLobby"
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Position = UDim2.fromScale(0.5, 0.5)
menu.Size = UDim2.new(0.84, 0, 0.90, 0)
menu.BackgroundColor3 = Color3.fromRGB(27, 35, 35)
menu.BorderSizePixel = 0
menu.Visible = false
menu.SelectionGroup = true
menu.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
menu.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
menu.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
menu.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
menu.Parent = gui
local menuLimit = Instance.new("UISizeConstraint")
menuLimit.MaxSize = Vector2.new(360, 350)
menuLimit.Parent = menu
local menuCorner = Instance.new("UICorner")
menuCorner.CornerRadius = UDim.new(0, 12)
menuCorner.Parent = menu

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -62, 0, 38)
status.Position = UDim2.fromOffset(12, 5)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(247, 223, 177)
status.Font = Enum.Font.GothamBold
status.TextSize = 13
status.TextTruncate = Enum.TextTruncate.AtEnd
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = menu
local close = duelButton(menu, "Close", "×", UDim2.fromOffset(35, 32),
    UDim2.new(1, -44, 0, 7))
close.Modal = true
local soloTab = duelButton(menu, "SoloDuels", "1v1",
    UDim2.new(0.5, -16, 0, 36), UDim2.fromOffset(12, 47))
local teamTab = duelButton(menu, "TeamDuels", "2v2",
    UDim2.new(0.5, -16, 0, 36), UDim2.new(0.5, 4, 0, 47))
local search = duelButton(menu, "Search", L("FIND OPPONENT"),
    UDim2.new(1, -24, 0, 38), UDim2.fromOffset(12, 91))
local invite = duelButton(menu, "AcceptInvite", "",
    UDim2.new(1, -124, 0, 38), UDim2.fromOffset(12, 91))
local decline = duelButton(menu, "DeclineInvite", "DECLINE",
    UDim2.fromOffset(94, 38), UDim2.new(1, -106, 0, 91))
decline.Visible = false

local roster = Instance.new("ScrollingFrame")
roster.Name = "LobbyPlayers"
roster.BackgroundTransparency = 1
roster.BorderSizePixel = 0
roster.ScrollBarThickness = 4
roster.CanvasSize = UDim2.fromOffset(0, 0)
roster.AutomaticCanvasSize = Enum.AutomaticSize.Y
roster.Parent = menu
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 5)
list.SortOrder = Enum.SortOrder.Name
list.Parent = roster

local train = duelButton(menu, "SoloPractice", L("TRAIN SOLO  ·  RANGE"),
    UDim2.new(1, -24, 0, 36), UDim2.fromOffset(12, 133))
train.Visible = false
train.Selectable = false
local rangeRequest, rangeError

local emptyRoster = Instance.new("TextLabel")
emptyRoster.Name = "NoInviteTargets"
emptyRoster.Size = UDim2.new(1, -24, 0, 34)
emptyRoster.Position = UDim2.fromOffset(12, 91)
emptyRoster.BackgroundTransparency = 1
emptyRoster.Font = Enum.Font.GothamMedium
emptyRoster.TextSize = 13
emptyRoster.TextWrapped = true
emptyRoster.TextXAlignment = Enum.TextXAlignment.Left
emptyRoster.TextYAlignment = Enum.TextYAlignment.Top
emptyRoster.TextColor3 = Color3.fromRGB(190, 203, 198)
emptyRoster.Text = L("No players available to invite in this server.")
emptyRoster.Visible = false
emptyRoster.Parent = menu

local currentTab = Color3.fromRGB(94, 81, 50)
local availableTab = Color3.fromRGB(55, 65, 61)
local teammateAttribute = "IronYardDuelTeammate"
local selectedTeamFormat = false
local states = {
    TEAM_CANCELLED = "TEAMMATE CANCELLED THE SEARCH",
    TEAM_PARTNER_LEFT = "TEAMMATE LEFT THE SERVER",
    SEARCHING = "LOOKING FOR A 1v1",
    INVITED = "WAITING FOR INVITE RESPONSE",
    CONNECTING = "CONNECTING TO DUEL…",
    RETURNING = "RETURNING TO FFA…",
    FAILED = "CONNECTION FAILED · TRY AGAIN",
    DUEL_PARTNER_LEFT = "OPPONENT LEFT BEFORE TRANSFER",
    UNAVAILABLE = "PLAYER UNAVAILABLE",
    INVITE_EXPIRED = "INVITATION EXPIRED",
    INVITE_TARGET_LEFT = "INVITED PLAYER LEFT THE SERVER",
    INVITE_TARGET_BUSY = "PLAYER JOINING ANOTHER DUEL",
    INVITE_DECLINED = "INVITATION DECLINED",
    INVITE_COOLDOWN = "REINVITE BLOCKED · TRY AGAIN LATER",
}

local REINVITE_ATTRIBUTE = "IronYardDuelReinviteDeadlines"
local reinviteDeadlines = {}
local inviteRows = {}
local countdownTask
local REQUEST_CONFIRMATION_SECONDS = 3
local readyRequest
local requestPending = false
local activeOutgoingRecipient

local function gamepadActive()
    return GamepadCombatPolicy.isGamepad(UserInputService:GetLastInputType().Name)
end

local pendingDrillRequest
local function updateDrillAction()
    local session = PracticeMode.session(player)
    local drill = PracticeMode.drill(player)
    local mode = PracticeMode.drillMode(player)
    local drillActive = drill and not drill.finished
    if pendingDrillRequest and (pendingDrillRequest.session ~= session
        or (drill and drill.id > pendingDrillRequest.previousId)) then
        pendingDrillRequest = nil
    end
    drillAction.Visible = PracticeMode.active(player) and not drillActive and not player:GetAttribute("IronYardSpar")
        and playerGui:GetAttribute("IronYardSettingsOpen") ~= true
        and playerGui:GetAttribute("IronYardHub") ~= true and not GuiService.MenuIsOpen
    drillModeAction.Visible = drillAction.Visible
    drillAction.Interactable = drillAction.Visible and not pendingDrillRequest
    drillModeAction.Interactable = drillAction.Interactable
    if not drillAction.Visible then return end

    local touch = UserInputService.TouchEnabled
    local text = drill and drill.mode == mode and L("RETRY") or L("DRILL")
    local modeText = L("DRILLS") .. " ›"
    if gamepadActive() then
        text = touch and ("R3\n" .. text) or (text .. "  ·  R3")
        modeText = (touch and "LT+R3\n" or "LT+R3 · ") .. modeText
    elseif not touch then
        text ..= "  ·  V"
        modeText = "B · " .. modeText
    end
    drillAction.Text = pendingDrillRequest and "…" or text
    drillModeAction.Text = modeText
end

local function openTrainingMenu()
    updateDrillAction()
    if not drillModeAction.Interactable then return end
    playerGui:SetAttribute("IronYardOpenTraining", os.clock())
end

local function requestPracticeDrill()
    updateDrillAction()
    if not drillAction.Interactable then return end
    local drill = PracticeMode.drill(player)
    local request = { session = PracticeMode.session(player), previousId = drill and drill.id or 0,
        mode = PracticeMode.drillMode(player) }
    pendingDrillRequest = request
    updateDrillAction()
    remotes.StartPracticeDrill:FireServer(request.session, request.previousId, request.mode)
    task.delay(REQUEST_CONFIRMATION_SECONDS, function()
        if pendingDrillRequest ~= request then return end
        pendingDrillRequest = nil
        updateDrillAction()
    end)
end

local function syncMenuSelection()
    local selected = GuiService.SelectedObject
    local ownsSelection = selected and selected:IsDescendantOf(menu)
    if not menu.Visible or GuiService.MenuIsOpen or not gamepadActive() then
        if ownsSelection then GuiService.SelectedObject = nil end
        return
    end
    if requestPending and readyRequest.targetId and not readyRequest.invitation then
        if ownsSelection then GuiService.SelectedObject = nil end
        return
    end
    if ownsSelection and selected.Visible and selected.Interactable and selected.Selectable then return end
    GuiService.SelectedObject = (invite.Selectable and invite)
        or (search.Selectable and search)
        or (teamTab.Selectable and teamTab)
        or close
end

local function updateQuickCancel()
    quickCancel.Text = L("CANCEL")
    quickCancel.Visible = duelToggle.Visible and not menu.Visible
        and not requestPending
        and playerGui:GetAttribute("IronYardSettingsOpen") ~= true
        and (player:GetAttribute("IronYardDuelTravel") == "SEARCHING"
            or player:GetAttribute("IronYardDuelTravel") == "TEAM_SEARCHING")
        and player:GetAttribute("IronYardDuelReady") == true
end

local function setMenu(visible)
    if menu.Visible == visible then return end
    menu.Visible = visible
    if not visible and countdownTask then
        task.cancel(countdownTask)
        countdownTask = nil
    end
    gui.DisplayOrder = visible and 45 or 20
    playerGui:SetAttribute("IronYardDuelMenuOpen", visible)
    updateQuickCancel()
    syncMenuSelection()
end

local function refreshInviteRows()
    if countdownTask then
        task.cancel(countdownTask)
        countdownTask = nil
    end
    if not menu.Visible then return end
    local empty = roster.Visible and next(inviteRows) == nil
    local ready = player:GetAttribute("IronYardDuelReady") == true
    local localRoom = Workspace:GetAttribute("IronYardDuelLocal")
    train.Visible = empty and not selectedTeamFormat and not ready and not readyRequest
        and (not localRoom or #Players:GetPlayers() == 1)
    train.Position = roster.Position
    train.Interactable = train.Visible and not rangeRequest
    train.Selectable = train.Interactable
    train.Text = rangeRequest and L("ENTERING RANGE…") or L(rangeError) or L("TRAIN SOLO  ·  RANGE")
    emptyRoster.Visible = empty and not train.Visible
    emptyRoster.Text = selectedTeamFormat
        and L("No teammates available. Invite a player here to search as a pair.")
        or (ready and L("Searching for a rival. Cancel to train solo.")
            or localRoom and L("Both players must select FIND OPPONENT.")
            or L("No players available to invite in this server."))

    local now = Workspace:GetServerTimeNow()
    local nextRefresh = math.huge
    for userId, row in pairs(inviteRows) do
        local deadline = reinviteDeadlines[tostring(userId)]
        local remaining = type(deadline) == "number" and deadline - now or 0
        local blocked = remaining > 0
        local seconds = math.ceil(remaining)
        local invited = userId == activeOutgoingRecipient
        local text = invited and (L("INVITED  ") .. row.name)
            or (blocked and string.format(L("WAIT %ds  ·  %s"), seconds, row.name))
            or ((selectedTeamFormat and L("TEAM UP  ") or L("INVITE  ")) .. row.name)
        if row.button.Text ~= text then row.button.Text = text end
        local available = roster.Visible and not invited and not blocked and not requestPending and not rangeRequest
        row.button.Interactable = available
        row.button.Selectable = available
        row.button.AutoButtonColor = available
        if blocked then
            nextRefresh = math.min(nextRefresh, remaining - seconds + 1)
        end
    end
    syncMenuSelection()
    if nextRefresh < math.huge then
        countdownTask = task.delay(math.max(0.02, nextRefresh), function()
            countdownTask = nil
            refreshInviteRows()
        end)
    end
end

local function readReinviteDeadlines()
    local raw = player:GetAttribute(REINVITE_ATTRIBUTE)
    reinviteDeadlines = {}
    if type(raw) == "string" then
        local ok, deadlines = pcall(HttpService.JSONDecode, HttpService, raw)
        if ok and type(deadlines) == "table" then reinviteDeadlines = deadlines end
    end
    refreshInviteRows()
end

local function removeInviteRow(other)
    local row = inviteRows[other.UserId]
    if not row or row.player ~= other then return false end
    inviteRows[other.UserId] = nil
    if GuiService.SelectedObject == row.button then GuiService.SelectedObject = nil end
    row.button:Destroy()
    return true
end

local function canInvite(other)
    local travel = other:GetAttribute("IronYardDuelTravel")
    return other.Parent == Players and other ~= player and not PracticeMode.active(other)
        and not Workspace:GetAttribute("IronYardDuelLocal")
        and travel ~= "CONNECTING" and travel ~= "RETURNING" and travel ~= "TEAM_SEARCHING"
end

local displayedInvitation
local displayedInviterId
local displayedInviteExpiry
local SEARCH_STARTED_ATTRIBUTE = "IronYardDuelSearchStartedAt"
local OUTGOING_INVITE_ATTRIBUTE = "IronYardDuelOutgoingInvite"
local duelClockTask
local returnPhase, returnRound, returnBout
local pendingReturn
local forfeitConfirmation
local function duelLabel()
    if duelClockTask then
        task.cancel(duelClockTask)
        duelClockTask = nil
    end

    local phase = Workspace:GetAttribute("NeonMatchPhase")
    local dedicated = Workspace:GetAttribute("IronYardDedicatedDuel") == true
    local state = player:GetAttribute("IronYardDuelTravel")
    local ready = player:GetAttribute("IronYardDuelReady") == true
    local invitation = player:GetAttribute("IronYardDuelInvitation")
    local canQueue = not dedicated and not PracticeMode.active(player)
        and Workspace:GetAttribute("IronYardMatchMode") ~= "DUEL" and phase ~= "RESULTS"
    local returnAvailable = dedicated and (phase == "WAITING" or phase == "COUNTDOWN" or phase == "DUEL_BREAK")
    returnPhase = returnAvailable and phase or nil
    returnRound = returnAvailable and Workspace:GetAttribute("NeonMatchRound") or nil
    returnBout = phase == "DUEL_BREAK" and Workspace:GetAttribute("IronYardDuelBout") or nil
    local shown = (canQueue or returnAvailable)
        and playerGui:GetAttribute("IronYardSettingsOpen") ~= true
    local teamSearching = state == "TEAM_SEARCHING"
    if teamSearching then selectedTeamFormat = true end
    local searching = canQueue and (state == "SEARCHING" or teamSearching) and ready
    local invited = canQueue and state == "INVITED" and ready
    local now = (shown and canQueue or readyRequest ~= nil) and Workspace:GetServerTimeNow() or 0
    local outgoing = player:GetAttribute(OUTGOING_INVITE_ATTRIBUTE)
    local outgoingId, outgoingExpiry, outgoingTeam
    if type(outgoing) == "string" then
        local recipient, expiry = outgoing:match("^(%d+):(%d+)$")
        if not recipient then
            recipient, expiry = outgoing:match("^(%d+):(%d+):2$")
            if recipient then outgoingTeam = true end
        end
        if recipient then
            outgoingId = tonumber(recipient)
            outgoingExpiry = tonumber(expiry) / 1000
        end
    end
    local incoming, incomingId, inviteExpiry, inviteSeconds, teamIncoming
    local nextRefresh = math.huge
    if pendingReturn then
        local left = pendingReturn.deadline - Workspace:GetServerTimeNow()
        if not returnAvailable or pendingReturn.phase ~= returnPhase or pendingReturn.round ~= returnRound
            or pendingReturn.bout ~= returnBout or left <= 0
            or state ~= pendingReturn.travel then
            pendingReturn = nil
        else
            nextRefresh = left
        end
    end
    if forfeitConfirmation then
        local left = forfeitConfirmation.deadline - Workspace:GetServerTimeNow()
        if phase ~= "DUEL_BREAK" or not shown or GuiService.MenuIsOpen
            or forfeitConfirmation.round ~= returnRound or forfeitConfirmation.bout ~= returnBout or left <= 0 then
            forfeitConfirmation = nil
        else
            nextRefresh = math.min(nextRefresh, left)
        end
    end
    if rangeRequest then
        local notice = player:GetAttribute("IronYardPracticeNotice")
        local left = rangeRequest.deadline - Workspace:GetServerTimeNow()
        if not canQueue or ready or PracticeMode.session(player) ~= rangeRequest.session then
            rangeRequest, rangeError = nil, nil
        elseif (notice and notice ~= rangeRequest.notice) or left <= 0 then
            rangeError = notice ~= rangeRequest.notice and notice or L("NO REPLY · RETRY RANGE")
            rangeRequest = nil
        else
            nextRefresh = math.min(nextRefresh, left)
        end
    end
    local busy = state == "CONNECTING" or rangeRequest ~= nil
    local wasPending = requestPending
    requestPending = false
    if readyRequest then
        local resolved
        if readyRequest.invitation then
            resolved = invitation ~= readyRequest.invitation or now >= readyRequest.inviteExpiry
        elseif readyRequest.targetId then
            resolved = (state == "INVITED" and outgoingId == readyRequest.targetId
                    and outgoingExpiry > now and outgoingTeam == readyRequest.teamInvite)
                or (teamSearching and readyRequest.teamInvite
                    and player:GetAttribute(teammateAttribute) == readyRequest.targetId)
                or (state ~= readyRequest.previousState and (state == "UNAVAILABLE" or state == "INVITE_COOLDOWN"))
        else
            resolved = ready == readyRequest.enabled
        end
        if resolved or busy or dedicated or Workspace:GetAttribute("IronYardMatchMode") == "DUEL"
            or now >= readyRequest.deadline + REQUEST_CONFIRMATION_SECONDS then
            readyRequest = nil
        elseif now < readyRequest.deadline then
            requestPending = true
            nextRefresh = readyRequest.deadline - now
        else
            nextRefresh = readyRequest.deadline + REQUEST_CONFIRMATION_SECONDS - now
        end
        if readyRequest and readyRequest.inviteExpiry then
            nextRefresh = math.min(nextRefresh, readyRequest.inviteExpiry - now)
        end
    end
    if shown and canQueue and not busy and type(invitation) == "string" then
        local sender, expiryMillis = invitation:match("^(%d+):%d+:(%d+)$")
        if not sender then
            sender, expiryMillis = invitation:match("^(%d+):%d+:(%d+):2$")
            teamIncoming = sender ~= nil
        end
        if sender then
            incomingId = tonumber(sender)
            inviteExpiry = tonumber(expiryMillis) / 1000
            local remaining = inviteExpiry - now
            if remaining > 0 then
                incoming = Players:GetPlayerByUserId(incomingId)
                if incoming then
                    inviteSeconds = math.ceil(remaining)
                    nextRefresh = math.min(nextRefresh, remaining - inviteSeconds + 1)
                end
            end
        end
    end
    local elapsedText
    local startedAt = player:GetAttribute(SEARCH_STARTED_ATTRIBUTE)
    if searching and shown and type(startedAt) == "number" then
        local elapsed = math.max(0, now - startedAt)
        local seconds = math.floor(elapsed)
        if seconds >= 6000 then
            elapsedText = "99m+"
        else
            elapsedText = string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
            nextRefresh = math.min(nextRefresh, seconds + 1 - elapsed)
        end
    end
    local outgoingSeconds, outgoingRecipient, teamOutgoing
    activeOutgoingRecipient = nil
    if invited and shown and outgoingExpiry and outgoingExpiry > now then
        local remaining = outgoingExpiry - now
        outgoingSeconds = math.ceil(remaining)
        outgoingRecipient = Players:GetPlayerByUserId(outgoingId)
        activeOutgoingRecipient = outgoingId
        teamOutgoing = outgoingTeam
        nextRefresh = math.min(nextRefresh, remaining - outgoingSeconds + 1)
    end
    if teamOutgoing then selectedTeamFormat = true end
    local opponentLeft = state == "INVITE_TARGET_LEFT" or state == "DUEL_PARTNER_LEFT"
    local controller = gamepadActive()
    duelToggle.Visible = shown
    duelToggle.Interactable = state ~= "RETURNING" and not busy and not pendingReturn
    close.Text = controller and "R3" or "×"
    if not shown or returnAvailable or state == "CONNECTING" then setMenu(false) end

    local touch = UserInputService.TouchEnabled
    local format = (teamSearching or teamOutgoing) and "2v2" or player:GetAttribute("IronYardRatedSearch") and "ELO" or "1v1"
    if rangeRequest then
        duelToggle.Text = touch and "…" or L("RANGE…")
    elseif returnAvailable then
        duelToggle.Text = (pendingReturn or state == "RETURNING") and (touch and "…" or L("RETURNING…"))
            or (phase == "DUEL_BREAK" and (controller and "R3 · " or "") .. L(forfeitConfirmation and "CONFIRM?" or "FORFEIT"))
            or (controller and (touch and "R3\nFFA" or "R3 · FFA") or (touch and "FFA" or L("BACK TO FFA")))
    elseif busy then
        duelToggle.Text = touch and "…" or L("CONNECTING…")
    elseif requestPending then
        duelToggle.Text = touch and "DUELS\n…" or L("DUELS · SENDING")
    elseif incoming then
        duelToggle.Text = (teamIncoming and "2v2" or "1v1") .. (touch and " !" or L(" · INVITE"))
    elseif readyRequest or state == "FAILED" or state == "INVITE_DECLINED" or opponentLeft
        or state == "TEAM_PARTNER_LEFT" or state == "TEAM_CANCELLED" or state == "INVITE_COOLDOWN"
        or state == "INVITE_TARGET_BUSY" or state == "UNAVAILABLE" or state == "INVITE_EXPIRED" then
        duelToggle.Text = touch and "DUELS !" or L("DUELS · STATUS")
    elseif searching then
        duelToggle.Text = format .. (touch and "" or L(" · SEARCHING"))
    elseif invited then
        duelToggle.Text = touch and L("SENT") or (format .. L(" · SENT"))
    else
        duelToggle.Text = controller and (touch and "R3\nDUELS" or "R3 · DUELS") or (touch and "DUELS" or "V · DUELS")
    end
    if not requestPending then
        local seconds = inviteSeconds or (not readyRequest and outgoingSeconds)
        if seconds then
            duelToggle.Text ..= string.format("\n%ds", seconds)
        elseif not readyRequest and elapsedText then
            duelToggle.Text ..= "\n" .. elapsedText
        end
    end
    local currentStatus = outgoingSeconds and string.format("%s · %ds · %s",
        teamOutgoing and L("2v2 · WAITING FOR TEAMMATE") or L("1v1 INVITE"), outgoingSeconds,
        outgoingRecipient and outgoingRecipient.DisplayName or L("SENT"))
        or (elapsedText and not teamSearching and (format..L(" SEARCH  ·  ") .. elapsedText))
        or (L(states[state]) or (selectedTeamFormat and L("INVITE A TEAMMATE\nSearch together across servers") or L("1v1 DUEL  ·  AUTO SEARCH")))
    if teamSearching then
        local teammateId = player:GetAttribute(teammateAttribute)
        local teammate = type(teammateId) == "number" and Players:GetPlayerByUserId(teammateId)
        local name = teammate and teammate.DisplayName or L("TEAMMATE")
        currentStatus = L("FINDING A TEAM\nWITH ") .. name
        if elapsedText then currentStatus ..= " · " .. elapsedText end
    elseif incoming then
        currentStatus = string.format("%s · %ds\n%s", teamIncoming and L("2v2 INVITE") or L("1v1 INVITE"),
            inviteSeconds, incoming.DisplayName)
    end
    if searching and not teamSearching and #Players:GetPlayers() <= 1 then
        currentStatus = L("SEARCHING · NO OTHER PLAYER") .. "\n" .. L("PRESS H THEN B FOR SOLO VS AI")
    end
    local replying = requestPending and readyRequest.invitation ~= nil
    local sendingInvite = requestPending and not replying and readyRequest.targetId ~= nil
    local pendingStatus = sendingInvite
        and ((readyRequest.teamInvite and L("SENDING 2v2 INVITE…\n") or L("SENDING INVITE…\n")) .. readyRequest.targetName)
        or L("WAITING FOR SERVER")
    local confirmationMissing = readyRequest and (not incoming or readyRequest.invitation == invitation)
    status.Text = rangeRequest and L("ENTERING RANGE…")
        or requestPending and pendingStatus
        or (confirmationMissing and L("NO CONFIRMATION · TRY AGAIN") or currentStatus)
    search.Text = requestPending and not replying and not sendingInvite
        and (readyRequest.enabled and L("SENDING REQUEST…") or L("CANCELLING…"))
        or (teamSearching and L("CANCEL TEAM SEARCH") or ready and L("CANCEL REQUEST") or L("FIND OPPONENT"))
    search.Visible = ready or not selectedTeamFormat
    search.Interactable = search.Visible and not busy and not requestPending
    search.Selectable = search.Interactable
    local formatsVisible = not Workspace:GetAttribute("IronYardDuelLocal")
    for _, tab in ipairs({soloTab, teamTab}) do
        local selected = (tab == teamTab) == selectedTeamFormat
        tab.BackgroundColor3 = selected and currentTab or availableTab
        tab.Visible = formatsVisible
        tab.Interactable = formatsVisible and not ready and not busy and not requestPending
        tab.Selectable = tab.Interactable
    end
    invite.Visible = incoming ~= nil
    decline.Visible = invite.Visible
    invite.Interactable = not requestPending and not rangeRequest
    decline.Interactable = invite.Interactable
    invite.Selectable = invite.Interactable and invite.Visible
    decline.Selectable = decline.Interactable and decline.Visible
    invite.Text = replying and readyRequest.enabled and L("ACCEPTING…")
        or (incoming and (teamIncoming and L("JOIN TEAM") or L("ACCEPT")) or "")
    decline.Text = replying and not readyRequest.enabled and L("DECLINING…") or L("DECLINE")
    displayedInvitation = invite.Visible and invitation or nil
    displayedInviterId = invite.Visible and incomingId or nil
    displayedInviteExpiry = invite.Visible and inviteExpiry or nil
    local actionTop = formatsVisible and 89 or 47
    search.Position = UDim2.fromOffset(12, actionTop)
    local inviteTop = actionTop + (search.Visible and 44 or 0)
    invite.Position = UDim2.fromOffset(12, inviteTop)
    decline.Position = UDim2.new(1, -106, 0, inviteTop)
    local top = inviteTop + (invite.Visible and 44 or 0)
    roster.Visible = (not busy or rangeRequest ~= nil) and not teamSearching and not invite.Visible and not player:GetAttribute("IronYardRatedSearch")
    if not roster.Visible then emptyRoster.Visible = false end
    roster.Position = UDim2.fromOffset(12, top)
    roster.Size = UDim2.new(1, -24, 1, -top - 8)
    emptyRoster.Position = roster.Position
    updateQuickCancel()
    if wasPending ~= requestPending or menu.Visible then refreshInviteRows() end
    syncMenuSelection()
    if nextRefresh < math.huge then
        duelClockTask = task.delay(math.max(0.02, nextRefresh), function()
            duelClockTask = nil
            duelLabel()
        end)
    end
end

local function sendReadyRequest(request)
    if requestPending then return end
    request.deadline = Workspace:GetServerTimeNow() + REQUEST_CONFIRMATION_SECONDS
    if request.targetName then request.previousState = player:GetAttribute("IronYardDuelTravel") end
    readyRequest = request
    duelLabel()
    remotes.SetDuelReady:FireServer(request.enabled, request.targetId, request.invitation, nil, request.teamInvite)
end

local function syncInviteRow(other)
    if not canInvite(other) then return removeInviteRow(other) end
    local previous = inviteRows[other.UserId]
    if previous then
        if previous.player == other then return false end
        removeInviteRow(previous.player)
    end

    local button = duelButton(roster, other.Name, L("INVITE  ") .. other.DisplayName,
        UDim2.new(1, -7, 0, 36), UDim2.fromOffset(0, 0))
    local row = { button = button, name = other.DisplayName, player = other }
    inviteRows[other.UserId] = row
    button.Activated:Connect(function()
        if not menu.Visible or requestPending or inviteRows[other.UserId] ~= row or not button.Interactable
            or not canInvite(other) then return end
        sendReadyRequest({
            enabled = true,
            targetId = other.UserId,
            targetName = row.name,
            teamInvite = selectedTeamFormat or nil,
        })
    end)
    return true
end

local function updateRoster()
    for _, other in ipairs(Players:GetPlayers()) do
        syncInviteRow(other)
    end
    refreshInviteRows()
end

local function toggleDuel()
    if not duelToggle.Visible or not duelToggle.Interactable or GuiService.MenuIsOpen then return end
    if Workspace:GetAttribute("IronYardDedicatedDuel") then
        if returnPhase and returnRound then
            if returnPhase == "DUEL_BREAK" then
                local now = Workspace:GetServerTimeNow()
                local confirmation = forfeitConfirmation
                if not confirmation or confirmation.round ~= returnRound or confirmation.bout ~= returnBout
                    or now >= confirmation.deadline then
                    forfeitConfirmation = {round = returnRound, bout = returnBout,
                        deadline = now + REQUEST_CONFIRMATION_SECONDS}
                    duelLabel()
                    return
                end
                forfeitConfirmation = nil
            end
            pendingReturn = {phase = returnPhase, round = returnRound, bout = returnBout, travel = player:GetAttribute("IronYardDuelTravel"),
                deadline = Workspace:GetServerTimeNow() + REQUEST_CONFIRMATION_SECONDS}
            duelLabel()
            remotes.ReturnToFfa:FireServer(returnPhase, returnRound, returnBout)
        end
        return
    end
    local opening = not menu.Visible
    if opening then rangeError = nil end
    if opening and not readyRequest and not player:GetAttribute("IronYardDuelReady")
        and not player:GetAttribute("IronYardDuelInvitation") then
        selectedTeamFormat = false
    end
    setMenu(opening)
    if opening then
        duelLabel()
        updateRoster()
    end
end

duelToggle.Activated:Connect(toggleDuel)
drillAction.Activated:Connect(requestPracticeDrill)
drillModeAction.Activated:Connect(openTrainingMenu)
quickCancel.Activated:Connect(function()
    updateQuickCancel()
    if quickCancel.Visible then sendReadyRequest({ enabled = false }) end
end)
close.Activated:Connect(function() setMenu(false) end)
for _, tab in ipairs({soloTab, teamTab}) do
    tab.Activated:Connect(function()
        if not menu.Visible or not tab.Interactable then return end
        selectedTeamFormat = tab == teamTab
        duelLabel()
    end)
end
train.Activated:Connect(function()
    if not menu.Visible or not train.Interactable or GuiService.MenuIsOpen or rangeRequest
        or readyRequest or player:GetAttribute("IronYardDuelReady") or PracticeMode.active(player)
        or player:GetAttribute("IronYardDuelTravel") == "CONNECTING" then return end
    local session = PracticeMode.session(player)
    rangeError = nil
    rangeRequest = {session = session, notice = player:GetAttribute("IronYardPracticeNotice"),
        deadline = Workspace:GetServerTimeNow() + REQUEST_CONFIRMATION_SECONDS}
    duelLabel()
    remotes.SetPracticeRange:FireServer(true, session)
end)
search.Activated:Connect(function()
    if not menu.Visible or not search.Visible or not search.Interactable then return end
    local start = player:GetAttribute("IronYardDuelReady") ~= true
    sendReadyRequest({ enabled = start })
    if start then setMenu(false) end
end)
local function replyToInvitation(accept)
    if menu.Visible and not requestPending and not rangeRequest and displayedInvitation then
        if Workspace:GetServerTimeNow() < displayedInviteExpiry then
            sendReadyRequest({
                enabled = accept,
                targetId = displayedInviterId,
                invitation = displayedInvitation,
                inviteExpiry = displayedInviteExpiry,
            })
        else
            duelLabel()
        end
    end
end
invite.Activated:Connect(function() replyToInvitation(true) end)
decline.Activated:Connect(function() replyToInvitation(false) end)
UserInputService.InputBegan:Connect(function(input, used)
    if used or playerGui:GetAttribute("IronYardSettingsOpen") == true then return end
    if playerGui:GetAttribute("IronYardHub") then return end
    local gamepadShortcut = input.KeyCode == Enum.KeyCode.ButtonR3
        and GamepadCombatPolicy.isGamepad(input.UserInputType.Name)
    local practicing = PracticeMode.active(player)
    if practicing and (input.KeyCode == Enum.KeyCode.B
        or (gamepadShortcut and UserInputService:IsGamepadButtonDown(input.UserInputType, Enum.KeyCode.ButtonL2))) then
        openTrainingMenu()
    elseif input.KeyCode == Enum.KeyCode.V or gamepadShortcut then
        if practicing then requestPracticeDrill() else toggleDuel() end
    end
end)
UserInputService.LastInputTypeChanged:Connect(duelLabel)
UserInputService.LastInputTypeChanged:Connect(updateDrillAction)
GuiService.MenuOpened:Connect(function()
    forfeitConfirmation = nil
    duelLabel()
    syncMenuSelection()
end)
GuiService.MenuClosed:Connect(syncMenuSelection)
GuiService.MenuOpened:Connect(updateDrillAction)
GuiService.MenuClosed:Connect(updateDrillAction)
for _, name in ipairs({
    "KitLanguage", "IronYardPracticeNotice", "IronYardDuelReady", "IronYardDuelTravel", "IronYardDuelInvitation", SEARCH_STARTED_ATTRIBUTE,
    OUTGOING_INVITE_ATTRIBUTE, teammateAttribute,
}) do
    player:GetAttributeChangedSignal(name):Connect(duelLabel)
end
player:GetAttributeChangedSignal(REINVITE_ATTRIBUTE):Connect(readReinviteDeadlines)
readReinviteDeadlines()
playerGui:GetAttributeChangedSignal("IronYardSettingsOpen"):Connect(function()
    duelLabel()
    updateDrillAction()
end)
local travelConnections = {}
local function watchRosterPlayer(other)
    if other == player or travelConnections[other] then return end
    local function refreshRow()
        if travelConnections[other] and menu.Visible and syncInviteRow(other) then
            refreshInviteRows()
        end
    end
    travelConnections[other] = {
        other:GetAttributeChangedSignal("IronYardDuelTravel"):Connect(refreshRow),
        other:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(refreshRow),
    }
    if menu.Visible and syncInviteRow(other) then refreshInviteRows() end
    task.defer(duelLabel)
end
playerGui:GetAttributeChangedSignal("IronYardOpenDuels"):Connect(function()
    if not menu.Visible and not PracticeMode.active(player) then toggleDuel() end
end)
Players.PlayerAdded:Connect(watchRosterPlayer)
Players.PlayerRemoving:Connect(function(other)
    local connections = travelConnections[other]
    if not connections then return end
    travelConnections[other] = nil
    for _, connection in ipairs(connections) do connection:Disconnect() end
    if removeInviteRow(other) then refreshInviteRows() end
    task.defer(duelLabel)
end)
for _, other in ipairs(Players:GetPlayers()) do watchRosterPlayer(other) end
Workspace:GetAttributeChangedSignal("IronYardDuelLocal"):Connect(function()
    if menu.Visible then updateRoster() end
end)

local eliminations = nil
local statsConnection = nil
local statsGeneration = 0
local drillClockTask
local FIRST_RECORD_GOAL = "1 TARGET TO SET A BEST"
local countdownBestLabels = {
    READY = "PERSONAL BEST TO BEAT",
    STUDIO = "SESSION BEST TO BEAT",
    SAVING = "BEST SAVING",
    SAVE_RETRY = "BEST UNSAVED",
}

local function practiceReadout()
    local spar=player:GetAttribute("IronYardSpar")
    if spar then return L("SPARRING  /  EVADE + FIRE"),MatchLanguage.spar(player,spar),nil,L("RED FLASH · SIDESTEP") end
    local drill = PracticeMode.drill(player)
    if drill then
        local now = Workspace:GetServerTimeNow()
        local title = drill.mode == PracticeMode.OPEN_DRILL and L("DRILL") or (L(PracticeMode.drillLabel(drill.mode)) .. L(" DRILL"))
        if now < drill.startsAt then
            local remaining = drill.startsAt - now
            local seconds = math.ceil(remaining)
            local best, status = PracticeMode.drillBest(player, drill.mode)
            local score, goal = L("GET READY"), L("LOADING PERSONAL BEST")
            if best then
                score = PracticeMode.drillReadout(best, L)
                goal = L(countdownBestLabels[status]) or L("LAST KNOWN BEST")
            elseif status == "READY" or status == "STUDIO" then
                goal = L(FIRST_RECORD_GOAL)
            elseif status == "LOAD_RETRY" then
                goal = L("PERSONAL BEST UNAVAILABLE")
            end
            return string.format(L("%s STARTS IN %ds"), title, seconds), score, remaining - seconds + 1, goal
        elseif now < drill.endsAt then
            local remaining = drill.endsAt - now
            local seconds = math.ceil(remaining)
            local best, status = PracticeMode.drillBest(player, drill.mode)
            return string.format("%s  /  %ds", title, seconds), PracticeMode.drillReadout(drill, L),
                remaining - seconds + 1, PracticeMode.liveGoal(drill, best, status, L)
        elseif not drill.finished then
            return title, L("TIME UP")
        elseif now < drill.endsAt + 8 then
            local resultTitle = string.format(L("%s COMPLETE"),title)
            local best, status = PracticeMode.drillBest(player, drill.mode)
            local matchesBest = best and PracticeMode.encodeDrillBest(best) == PracticeMode.encodeDrillBest(drill)
            if matchesBest and (drill.newBest or not drill.baselineKnown) then
                if status == "STUDIO" and drill.newBest then
                    resultTitle = drill.previousBest and L("NEW SESSION BEST") or L("FIRST SESSION BEST")
                elseif status == "SAVING" then
                    resultTitle = L("SAVING PERSONAL BEST")
                elseif status == "SAVE_RETRY" then
                    resultTitle = L("PERSONAL BEST UNSAVED")
                elseif status == "READY" then
                    if not drill.baselineKnown then
                        resultTitle = L("PERSONAL BEST SAVED")
                    elseif not drill.previousBest then
                        resultTitle = L("FIRST PERSONAL BEST")
                    else
                        resultTitle = drill.mode == PracticeMode.OPEN_DRILL and L("NEW PERSONAL BEST")
                            or string.format(L("NEW %s BEST"), L(PracticeMode.drillLabel(drill.mode)))
                    end
                end
            end

            local previousBest = drill.previousBest
            if not drill.baselineKnown and status == "READY" and best
                and PracticeMode.betterDrillBest(best, drill) then
                previousBest = best
            end
            local comparison
            if previousBest then
                comparison = PracticeMode.drillBestGap(drill, previousBest, L)
            elseif (drill.baselineKnown or status == "READY") and not best and drill.targetsDown == 0 then
                comparison = L(FIRST_RECORD_GOAL)
            elseif not drill.baselineKnown and not matchesBest then
                comparison = L("PREVIOUS BEST UNAVAILABLE")
            end
            return resultTitle, PracticeMode.drillReadout(drill, L), math.min(1, drill.endsAt + 8 - now), comparison
        end
    end

    local shots, hits, targets, revision = PracticeMode.stats(player)
    local detailText = L("TRY ALL 8 WEAPONS")
    if shots > 0 then
        local accuracy = PracticeMode.accuracy(shots, hits)
        detailText = string.format(L("%d%% ACC  ·  %d/%d HITS  ·  %d DOWN"), accuracy, hits, shots, targets)
    elseif revision and revision > 0 then
        detailText = L("0/0 HITS  ·  0 DOWN")
    end
    local mode = PracticeMode.drillMode(player)
    local title = mode == PracticeMode.OPEN_DRILL and L("IRON YARD  /  PRACTICE RANGE")
        or (L("PRACTICE RANGE  /  ") .. L(PracticeMode.drillLabel(mode)))
    local settingsKey = gamepadActive() and "START" or (UserInputService.TouchEnabled and "SET" or "M")
    local sparResult=MatchLanguage.spar(player,player:GetAttribute("IronYardSparResult"))
    if not sparResult and shots>0 then
        title=PracticeMode.impactLabel(player,playerGui:GetAttribute(PracticeMode.IMPACT_ATTRIBUTE),L) or title
    end
    return title, sparResult or detailText, nil, settingsKey .. L("  ›  BACK TO FFA")
end

local function update()
    -- The first-match mission occupies this exact top lane temporarily,
    -- never stack both cards over the mobile weapon selection.
    top.Visible = playerGui:GetAttribute("IronYardBriefingOpen") ~= true
    local phase = Workspace:GetAttribute("NeonMatchPhase") or "WAITING"
    local count = Workspace:GetAttribute("NeonMatchRound") or 0
    local seconds = Workspace:GetAttribute("NeonMatchTimeLeft") or 0
    local target = Workspace:GetAttribute("NeonMatchScoreLimit") or 15
    local botCount = Workspace:GetAttribute("NeonBotCount") or 0
    local matchMode = Workspace:GetAttribute("IronYardMatchMode") or "FFA"
    local readyCount = Workspace:GetAttribute("IronYardDuelReadyCount") or 0
    local duelBout = Workspace:GetAttribute("IronYardDuelBout") or 0
    local duelArena = Workspace:GetAttribute("IronYardDuelArena")
    local arenaTitle = DuelSpawnPlan.arenaLabel(duelArena)
    local duelScoreA = Workspace:GetAttribute("IronYardDuelScoreA") or 0
    local duelScoreB = Workspace:GetAttribute("IronYardDuelScoreB") or 0
    local duelAId = Workspace:GetAttribute("IronYardDuelPlayerA")
    local duelBId = Workspace:GetAttribute("IronYardDuelPlayerB")
    local teamDuel = Workspace:GetAttribute("IronYardDuelSize") == 4
    local side = teamDuel and DuelReadout.sideIn(Workspace, player.UserId)
    local scoreReaderId = side == "A" and duelAId or side == "B" and duelBId or player.UserId
    local myWins, rivalWins = DuelReadout.scores(scoreReaderId,
        duelAId, duelBId, duelScoreA, duelScoreB)
    local lastDuelResult = Workspace:GetAttribute("IronYardDuelLastResult")
    local boutLabel = DuelReadout.boutLabel(lastDuelResult,
        scoreReaderId, duelAId, duelBId)
    local kills = eliminations and eliminations.Value or 0
    local clock = string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)

    local headerText, detailText, noteText
    local headerColor = HEADER_COLOR
    if PracticeMode.active(player) then
        local nextRefresh
        headerText, detailText, nextRefresh, noteText = practiceReadout()
        if nextRefresh and not drillClockTask then
            drillClockTask = task.delay(math.max(0.02, nextRefresh), function()
                drillClockTask = nil
                update()
            end)
        end
    elseif matchMode == "GUN_GAME" and phase ~= "COUNTDOWN" and phase ~= "WAITING" then
        local stage = tostring(player:GetAttribute("IronYardGunGameStage") or "1/7")
        local weaponId = player:GetAttribute("IronYardGunGameWeapon")
        local weaponDef = type(weaponId) == "string" and WeaponConfig.get(weaponId) or nil
        local weaponName = weaponDef and weaponDef.displayName or "Throwing Knife"
        if phase == "LIVE" then
            headerText = string.format(L("ROUND %d  |  %s"), count, clock)
            detailText = string.format(L("STAGE %s"), stage) .. "   |   " .. weaponName
                .. string.format("   |   %d BOTS", botCount)
        else
            headerText = L("ROUND FINISHED")
            local who = Workspace:GetAttribute("NeonMatchWinner") or "DRAW"
            detailText = (who == "DRAW" and L("DRAW") or L("WINNER: ") .. who) .. "  |  " .. clock
        end
    elseif matchMode == "DUEL" and phase ~= "COUNTDOWN" and phase ~= "WAITING" then
        local score = myWins and string.format(teamDuel and L("TEAM %d : %d RIVALS") or L("YOU %d : %d RIVAL"),
            myWins, rivalWins)
            or string.format("A %d : %d B", duelScoreA, duelScoreB)
        if phase == "LIVE" then
            headerText = string.format("%s  |  %d · %s", arenaTitle, duelBout, clock)
            local spectating = playerGui:GetAttribute("IronYardSpectating")
            detailText = spectating and (L("SPECTATING TEAMMATE   /   ") .. score)
                or (L(DuelReadout.stakes(myWins, rivalWins)) .. "   /   " .. score)
        elseif phase == "DUEL_PREP" then
            headerText = string.format("%s  /  %ds   ·   %s",
                arenaTitle, math.clamp(seconds, 1, 3), score)
            local character = player.Character
            local pad = character and character:GetAttribute("IronYardDuelPad")
            local location = DuelSpawnPlan.padLabel(pad, duelArena) or L("PREPARE")
            detailText = L(location)
            if myWins then
                local rivalId = scoreReaderId == duelAId and duelBId or duelAId
                local rival = Players:GetPlayerByUserId(rivalId)
                if rival then
                    detailText ..= (teamDuel and L("  /  VS TEAM ") or "  /  VS ") .. rival.DisplayName
                end
            end
        elseif phase == "DUEL_BREAK" then
            headerText = L(boutLabel or "NEXT ROUND")
            if boutLabel == "ROUND WON" then headerColor = ROUND_WON_COLOR end
            if boutLabel == "ROUND LOST" then headerColor = ROUND_LOST_COLOR end
            local nextRound = Workspace:GetAttribute("IronYardDuelWaitingForSpawn")
                and L("WAITING FOR RESPAWN") or string.format(L("NEXT ROUND IN %ds"), seconds)
            detailText = score .. "   ·   " .. nextRound
        else
            headerText = L("DUEL FINISHED")
            local winner = Workspace:GetAttribute("NeonMatchWinner") or "DRAW"
            detailText = (winner=="DRAW" and L("DRAW") or winner)
                .. "   /   " .. score
        end
    elseif phase == "WAITING" then
        headerText = L("IRON YARD  |  FREIGHT TERMINAL")
        if Workspace:GetAttribute("IronYardDedicatedDuel") then
            local travel = player:GetAttribute("IronYardDuelTravel")
            if travel == "FAILED" then
                detailText = L("RETURN FAILED · TRY BACK TO FFA")
            elseif travel == "RETURNING" then
                detailText = L(states.RETURNING)
            else
                local waiting = teamDuel and string.format(L("2v2  ·  %d/4 ARRIVED"),
                    Workspace:GetAttribute("IronYardDuelArrivedCount") or 0) or L("WAITING FOR OPPONENT")
                detailText = seconds > 0 and string.format("%s  /  %ds", waiting, seconds) or waiting
            end
        else
            detailText = L("WAITING FOR OPERATORS")
        end
    elseif phase == "COUNTDOWN" then
        headerText = string.format(L("ROUND %d  |  STARTING"), count + 1)
        local localDuel = Workspace:GetAttribute("IronYardDuelLocal")
            and readyCount == 2 and #Players:GetPlayers() == 2
        detailText = (Workspace:GetAttribute("IronYardDedicatedDuel") or localDuel)
            and ((teamDuel and L("2v2 NEXT  /  ") or L("1v1 DUEL NEXT  /  ")) .. seconds .. "s")
            or string.format(L("FIRST TO %d ELIMINATIONS   /   %ds"), target, seconds)
    elseif phase == "LIVE" then
        headerText = string.format(L("ROUND %d  |  %s"), count, clock)
        local character = player.Character
        local shieldEnd = character and character:GetAttribute("NeonSpawnProtectedUntil") or 0
        local secondsOfShield = math.max(0, math.ceil(shieldEnd - Workspace:GetServerTimeNow()))
        local suffix = secondsOfShield > 0 and (L("  |  SHIELD ") .. secondsOfShield .. "s") or ""
        detailText = string.format(L("KILLS %d/%d   |   %d BOTS"), kills, target, botCount) .. suffix
    else
        headerText = L("ROUND FINISHED")
        local who = Workspace:GetAttribute("NeonMatchWinner") or "DRAW"
        detailText = (who == "DRAW" and L("DRAW") or L("WINNER: ") .. who) .. "  |  " .. clock
    end
    if phase == "LIVE" and matchMode ~= "DUEL"
        and Workspace:GetAttribute("IronYardSoloActive") == true then
        headerText ..= "  ·  " .. L("SOLO VS AI")
    end
    -- Server attributes may replicate redundantly. Only dirty text
    -- reaches Roblox UI properties; score/time changes remain immediate.
    if header.Text ~= headerText then header.Text = headerText end
    if header.TextColor3 ~= headerColor then header.TextColor3 = headerColor end
    if detail.Text ~= detailText then detail.Text = detailText end
    if drillNote.Text ~= (noteText or "") then drillNote.Text = noteText or "" end
    local showDrillNote = noteText ~= nil
    if drillNote.Visible ~= showDrillNote then drillNote.Visible = showDrillNote end
    updateDuelProgress(matchMode, phase, myWins, rivalWins)
end

UserInputService.LastInputTypeChanged:Connect(function()
    if PracticeMode.active(player) then update() end
end)

local function connectStats(stats)
    statsGeneration += 1
    local generation = statsGeneration
    if statsConnection then
        statsConnection:Disconnect()
        statsConnection = nil
    end
    eliminations = nil
    local kills = stats:FindFirstChild("Eliminations") or stats:WaitForChild("Eliminations", 10)
    -- A replacement leaderstats may arrive while the old WaitForChild
    -- is yielding. Never bind the obsolete value to the current HUD.
    if generation ~= statsGeneration or stats.Parent ~= player then return end
    if kills then
        eliminations = kills
        statsConnection = kills:GetPropertyChangedSignal("Value"):Connect(update)
    end
    update()
end

local existing = player:FindFirstChild("leaderstats")
if existing then task.defer(connectStats, existing) end
player.ChildAdded:Connect(function(child)
    if child.Name == "leaderstats" then
        connectStats(child)
    end
end)

playerGui:GetAttributeChangedSignal("IronYardBriefingOpen"):Connect(function()
    update()
    duelLabel()
end)
for _, name in ipairs({
    "NeonMatchPhase", "NeonMatchRound", "NeonMatchTimeLeft",
    "NeonMatchWinner", "NeonMatchScoreLimit", "NeonBotCount",
    "IronYardMatchMode", "IronYardDuelReadyCount", "IronYardDedicatedDuel", "IronYardDuelLocal",
    "IronYardDuelWaitingForSpawn", "IronYardDuelBout", "IronYardDuelScoreA", "IronYardDuelScoreB",
    "IronYardDuelPlayerA", "IronYardDuelPlayerB", "IronYardDuelLastResult", "IronYardDuelArena",
    "IronYardDuelPlayerA2", "IronYardDuelPlayerB2", "IronYardDuelSize", "IronYardDuelArrivedCount",
}) do
    Workspace:GetAttributeChangedSignal(name):Connect(function()
        update()
        duelLabel()
    end)
end
local duelPadConnection
local function bindDuelPad(character)
    if duelPadConnection then duelPadConnection:Disconnect() end
    duelPadConnection = character and character:GetAttributeChangedSignal("IronYardDuelPad"):Connect(update)
    update()
end
player.CharacterAdded:Connect(bindDuelPad)
player.CharacterRemoving:Connect(function() bindDuelPad(nil) end)
player:GetAttributeChangedSignal("IronYardDuelTravel"):Connect(update)
player:GetAttributeChangedSignal("KitLanguage"):Connect(update)
player:GetAttributeChangedSignal("KitLanguage"):Connect(updateDrillAction)
playerGui:GetAttributeChangedSignal("IronYardSpectating"):Connect(update)
playerGui:GetAttributeChangedSignal(PracticeMode.IMPACT_ATTRIBUTE):Connect(update)
playerGui:GetAttributeChangedSignal("IronYardHub"):Connect(updateDrillAction)
for _,key in ipairs({"IronYardSpar","IronYardSparResult"}) do
    player:GetAttributeChangedSignal(key):Connect(function() updateDrillAction() update() end)
end
player:GetAttributeChangedSignal(PracticeMode.STATS_ATTRIBUTE):Connect(update)
player:GetAttributeChangedSignal(PracticeMode.DRILL_ATTRIBUTE):Connect(update)
player:GetAttributeChangedSignal(PracticeMode.DRILL_ATTRIBUTE):Connect(updateDrillAction)
player:GetAttributeChangedSignal(PracticeMode.DRILL_BEST_ATTRIBUTE):Connect(update)
player:GetAttributeChangedSignal(PracticeMode.DRILL_BEST_STATUS_ATTRIBUTE):Connect(update)
player:GetAttributeChangedSignal(PracticeMode.DRILL_MODE_ATTRIBUTE):Connect(function()
    updateDrillAction()
    update()
end)
for _, weaponId in ipairs(WeaponConfig.All) do
    local bestAttribute, statusAttribute = PracticeMode.drillBestAttributes(weaponId)
    player:GetAttributeChangedSignal(bestAttribute):Connect(update)
    player:GetAttributeChangedSignal(statusAttribute):Connect(update)
end
player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(function()
    if PracticeMode.active(player) then setMenu(false) end
    duelLabel()
    updateDrillAction()
    update()
end)
bindDuelPad(player.Character)
duelLabel()
updateDrillAction()
