-- IRON YARD / cinematic but lightweight FFA results card.
-- Every score, personal medal XP and winning identity comes from the server.
-- All frames are client-only and disappear outside RESULTS.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildInfo = require(Shared:WaitForChild("BuildInfo"))
local OperatorKit = require(Shared:WaitForChild("OperatorKit"))
local CareerReadout = require(Shared:WaitForChild("CareerReadout"))
local Objectives = require(Shared:WaitForChild("SessionObjectives"))
local OperatorFinishes = require(Shared:WaitForChild("OperatorFinishes"))
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))
local GunGame = require(Shared:WaitForChild("GunGame"))
local HudFit = require(Shared:WaitForChild("HudFit"))
local GamepadCombatPolicy = require(Shared:WaitForChild("GamepadCombatPolicy"))
local remotes = require(Shared:WaitForChild("PrecisionNet")).getRemotes(false)

local player = Players.LocalPlayer
local MatchLanguage = require(Shared:WaitForChild("MatchLanguage"))
local function L(text) return MatchLanguage.text(player,text) end
local playerGui = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "IronYardRoundResults"
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 30
gui.IgnoreGuiInset = false
gui.ResetOnSpawn = false
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Name = "ResultsCard"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.49)
root.Size = UDim2.fromOffset(434, 392)
root.BackgroundColor3 = Color3.fromRGB(30, 37, 37)
root.BackgroundTransparency = 0.05
root.BorderSizePixel = 0
root.Visible = false
root.SelectionGroup = true
root.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
root.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
root.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
root.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
root.Parent = gui

local scale = Instance.new("UIScale")
scale.Parent = root
local radius = Instance.new("UICorner")
radius.CornerRadius = UDim.new(0, 12)
radius.Parent = root
local border = Instance.new("UIStroke")
border.Color = Color3.fromRGB(211, 167, 97)
border.Thickness = 1.7
border.Transparency = 0.10
border.Parent = root

local stripe = Instance.new("Frame")
stripe.Name = "AmberRule"
stripe.BackgroundColor3 = Color3.fromRGB(209, 151, 81)
stripe.BorderSizePixel = 0
stripe.Position = UDim2.fromOffset(18, 61)
stripe.Size = UDim2.new(1, -36, 0, 2)
stripe.Parent = root

local function label(name, textSize, pos, size, color, align)
    local entry = Instance.new("TextLabel")
    entry.Name = name
    entry.Position = pos
    entry.Size = size
    entry.BackgroundTransparency = 1
    entry.Font = Enum.Font.GothamBold
    entry.TextColor3 = color
    entry.TextSize = textSize
    entry.TextTruncate = Enum.TextTruncate.AtEnd
    entry.TextXAlignment = align or Enum.TextXAlignment.Center
    entry.Text = ""
    entry.Parent = root
    return entry
end

local bone = Color3.fromRGB(244, 239, 223)
local muted = Color3.fromRGB(177, 185, 176)
local amber = Color3.fromRGB(233, 185, 104)
local green = Color3.fromRGB(139, 205, 155)

local title = label("ResultTitle", 24, UDim2.fromOffset(14, 14),
    UDim2.new(1, -28, 0, 38), amber)
local winnerLabel = label("Winner", 12, UDim2.fromOffset(16, 68),
    UDim2.new(1, -32, 0, 24), bone)
local personalLabel = label("MyResults", 14, UDim2.fromOffset(16, 99),
    UDim2.new(1, -32, 0, 29), bone)
local accuracyLabel = label("MatchAccuracy", 12, UDim2.fromOffset(16, 125),
    UDim2.new(1, -32, 0, 21), muted)
local xpLabel = label("EarnedXP", 13, UDim2.fromOffset(16, 151),
    UDim2.new(1, -32, 0, 24), amber)
local progressLabel = label("Rank", 11, UDim2.fromOffset(16, 177),
    UDim2.new(1, -32, 0, 18), muted)
local saveLabel = label("CareerSaveState", 10, UDim2.fromOffset(16, 198),
    UDim2.new(1, -32, 0, 16), muted)
local finishGoalLabel = label("CareerFinishGoal", 10, UDim2.fromOffset(16, 228),
    UDim2.new(1, -32, 0, 16), amber)

local objectiveLabel = label("SessionObjectives", 11, UDim2.fromOffset(16, 246),
    UDim2.new(1, -32, 0, 17), bone)

local track = Instance.new("Frame")
track.Name = "CareerProgressTrack"
track.Position = UDim2.fromOffset(37, 220)
track.Size = UDim2.new(1, -74, 0, 7)
track.BackgroundColor3 = Color3.fromRGB(68, 77, 74)
track.BorderSizePixel = 0
track.Parent = root
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = track
local fill = Instance.new("Frame")
fill.Name = "CareerProgressFill"
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
fill.BackgroundColor3 = amber
fill.Parent = track
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local leaderboard = {}
for rank = 1, 3 do
    leaderboard[rank] = label("Leaderboard" .. rank, 12,
        UDim2.fromOffset(27, 239 + rank * 25), UDim2.new(1, -54, 0, 23),
        rank == 1 and amber or muted)
end
local countdown = label("NextRound", 11,
    UDim2.fromOffset(16, 369), UDim2.new(1, -32, 0, 16), muted)

local function resultAction(name, text, offset)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Text = text
    button.Size = UDim2.fromOffset(164, 44)
    button.Position = UDim2.fromOffset(offset, 317)
    button.BackgroundColor3 = Color3.fromRGB(61, 72, 65)
    button.TextColor3 = bone
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.BorderSizePixel = 0
    button.Visible = false
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button
    button.Parent = root
    return button
end

local rematch = resultAction("Rematch", L("REMATCH"), 44)
local back = resultAction("BackToFFA", L("BACK TO FFA"), 226)
back.Modal = true
rematch.NextSelectionRight = back
back.NextSelectionLeft = rematch
local displayedResultsRound
local rematchRequest
local render
local REMATCH_CONFIRMATION_SECONDS = 3

local function renderRematch(canVote, closing, hasOpponent, readyCount, required)
    local ready = player:GetAttribute("IronYardDuelReady") == true
    if rematchRequest and (not canVote or rematchRequest.round ~= displayedResultsRound
        or rematchRequest.enabled == ready) then
        rematchRequest = nil
    end
    rematch.Interactable = canVote
    rematch.Text = closing and L("REMATCH CLOSED") or not hasOpponent and (required == 4 and L("PLAYER LEFT") or L("OPPONENT LEFT"))
        or rematchRequest and (rematchRequest.enabled and L("VOTING…") or L("CANCELLING…"))
        or string.format(ready and L("CANCEL  ·  %d/%d") or L("REMATCH  ·  %d/%d"), readyCount, required or 2)
end

local function syncResultSelection()
    local selected = GuiService.SelectedObject
    local ownsSelection = selected == rematch or selected == back
    rematch.Selectable = root.Visible and rematch.Visible and rematch.Interactable
    back.Selectable = root.Visible and back.Visible and back.Interactable
    if playerGui:GetAttribute("IronYardSettingsOpen") == true or GuiService.MenuIsOpen
        or not GamepadCombatPolicy.isGamepad(UserInputService:GetLastInputType().Name) then
        if ownsSelection then GuiService.SelectedObject = nil end
        return
    end
    if ownsSelection and selected.Selectable then return end
    if rematch.Selectable then
        GuiService.SelectedObject = rematch
    elseif back.Selectable then
        GuiService.SelectedObject = back
    elseif ownsSelection then
        GuiService.SelectedObject = nil
    end
end

rematch.Activated:Connect(function()
    if not root.Visible or not rematch.Visible or not rematch.Interactable or rematchRequest then return end
    local request = {
        enabled = player:GetAttribute("IronYardDuelReady") ~= true,
        round = displayedResultsRound,
    }
    -- Keep the button selectable while handling repeated activations here.
    -- A second gamepad press must not switch focus to Back to FFA.
    rematchRequest = request
    task.delay(REMATCH_CONFIRMATION_SECONDS, function()
        if rematchRequest ~= request then return end
        rematchRequest = nil
        render()
    end)
    render()
    remotes.SetDuelReady:FireServer(request.enabled, nil, nil, request.round)
end)
back.Activated:Connect(function()
    if not root.Visible or not back.Visible or not back.Interactable then return end
    remotes.ReturnToFfa:FireServer("RESULTS", displayedResultsRound)
end)

local function safeCount(attr)
    local value = player:GetAttribute(attr)
    return CareerReadout.count(value)
end

local function scoreValue(name)
    local stats = player:FindFirstChild("leaderstats")
    local stat = stats and stats:FindFirstChild(name)
    return stat and stat:IsA("IntValue") and math.max(0, stat.Value) or 0
end

local function finalSnapshot()
    local raw = Workspace:GetAttribute("IronYardFinalStandings")
    if typeof(raw) ~= "string" or raw == "" then return nil end
    local ok, parsed = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok and typeof(parsed) == "table" and typeof(parsed.standings) == "table" then
        return parsed
    end
    return nil
end

local function standings()
    local result = {}
    local raw = Workspace:GetAttribute("IronYardStandings")
    if typeof(raw) == "string" then
        local ok, parsed = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and typeof(parsed) == "table" then result = parsed end
    end
    return result
end

local function updateLayout()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    scale.Scale = HudFit.results(viewport.X, viewport.Y)
end

render = function()
    if Workspace:GetAttribute("NeonMatchPhase") ~= "RESULTS" or PracticeMode.active(player)
        or playerGui:GetAttribute("IronYardPodiumActive") == true then
        displayedResultsRound = nil
        rematchRequest = nil
        back.Visible = false
        rematch.Visible = false
        root.Visible = false
        syncResultSelection()
        return
    end
    local snapshot = finalSnapshot()
    local owner = snapshot and snapshot.winnerUserId
        or Workspace:GetAttribute("IronYardWinnerUserId") or 0
    local teamIndex, teamCaptain
    local teams = snapshot and snapshot.teams
    if teams then
        for index, members in ipairs(teams) do
            if table.find(members, player.UserId) then
                teamIndex, teamCaptain = index, members[1]
                break
            end
        end
    end
    local isWinner = teams and teamIndex ~= nil and snapshot.winnerTeam == teamIndex
        or not teams and owner ~= 0 and owner == player.UserId
    local winner = snapshot and snapshot.winner
        or Workspace:GetAttribute("NeonMatchWinner") or "DRAW"
    if teams and winner ~= "DRAW" then winner = L(winner) end
    local round = snapshot and snapshot.round
        or Workspace:GetAttribute("NeonMatchRound") or 0
    displayedResultsRound = round
    local isDuel = snapshot and snapshot.mode == "DUEL"
        or Workspace:GetAttribute("IronYardMatchMode") == "DUEL"
    local isGunGame = snapshot and snapshot.mode == "GUN_GAME"
        or (not snapshot and Workspace:GetAttribute("IronYardMatchMode") == "GUN_GAME")
    local seconds = Workspace:GetAttribute("NeonMatchTimeLeft") or 0
    local xp = safeCount("IronYardLifetimeXP")
    local level = math.max(1, safeCount("IronYardProgressLevel"))
    local rankInfo = CareerReadout.rank(xp, level)
    local careerStatus = player:GetAttribute("IronYardProgressStatus")
    local saveInfo = CareerReadout.save(careerStatus, xp, safeCount("IronYardSavedXP"), L)

    title.Text = isDuel and (isWinner and L("DUEL VICTORY") or L("DUEL COMPLETE"))
        or isGunGame and (isWinner and L("GUN GAME VICTORY") or L("GUN GAME COMPLETE"))
        or (isWinner and L("VICTORY") or (L("ROUND ") .. tostring(round) .. L(" COMPLETE")))
    if not isDuel and Workspace:GetAttribute("IronYardSoloActive") == true then
        title.Text ..= "  ·  " .. L("SOLO VS AI")
    end
    title.TextColor3 = isWinner and green or amber
    if isDuel and snapshot and snapshot.reason == "SPAWN_TIMEOUT" then
        winnerLabel.Text = L("DUEL CANCELLED / RESPAWN UNAVAILABLE")
    elseif isDuel and snapshot and snapshot.reason == "FORFEIT" then
        winnerLabel.Text = L("FORFEIT  /  ") .. string.sub(tostring(winner), 1, 30)
    elseif isDuel and snapshot and snapshot.reason == "LOBBY_CHANGED" then
        winnerLabel.Text = L("DUEL CANCELLED / LOBBY CHANGED")
    else
        winnerLabel.Text = winner == "DRAW" and L("MATCH DRAW")
            or (L("WINNER  /  ") .. string.sub(tostring(winner), 1, 30))
    end
    local myStanding = nil
    local participants = snapshot and #snapshot.standings or 0
    if snapshot then
        for _, entry in ipairs(snapshot.standings) do
            if not entry.bot and entry.userId == (teamCaptain or player.UserId) then
                myStanding = entry
                break
            end
        end
    end
    if isDuel and myStanding and participants == 2 then
        local other = snapshot.standings[1] == myStanding and snapshot.standings[2] or snapshot.standings[1]
        personalLabel.Text = string.format("%s   %d  :  %d   %s",
            teamIndex and L("YOUR TEAM") or L("YOU"), myStanding.eliminations or 0,
            other.eliminations or 0, teamIndex and L("RIVALS") or L("RIVAL"))
    elseif isGunGame and myStanding then
        personalLabel.Text = string.format(L("YOU  /  #%d OF %d   ·   STAGE %s"),
            myStanding.rank or 0, participants, GunGame.label(myStanding.stage or 1))
    elseif myStanding then
        personalLabel.Text = teamIndex
            and string.format(L("YOUR TEAM  /  %d ROUNDS WON"), myStanding.eliminations or 0)
            or isDuel and string.format(L("YOU  /  #%d OF %d   ·   %d ROUNDS WON"),
                myStanding.rank or 0, participants,
                myStanding.eliminations or 0)
            or string.format(
                L("YOU  /  #%d OF %d   ·   %d ELIMS   ·   %d DEATHS"),
                myStanding.rank or 0, participants,
                myStanding.eliminations or 0, myStanding.deaths or 0)
    elseif snapshot then
        personalLabel.Text = L("YOU  /  JOINED BETWEEN ROUNDS")
    else
        personalLabel.Text = string.format(L("YOU   /   %d ELIMS   ·   %d DEATHS"),
            scoreValue("Eliminations"), scoreValue("Deaths"))
    end
    local accuracy = snapshot and myStanding and snapshot.round == Workspace:GetAttribute("NeonMatchRound")
        and CareerReadout.matchAccuracy(
        player:GetAttribute("IronYardMatchAccuracy"), snapshot.round)
    accuracyLabel.Visible = not not accuracy
    accuracyLabel.Text = accuracy and (accuracy.shots == 0 and L("NO SHOTS FIRED")
        or string.format(L("%d%% ACCURACY · %d/%d HITS"), accuracy.percent, accuracy.hits, accuracy.shots)) or ""
    xpLabel.Text = string.format(L("+%d ROUND XP     /     %d CAREER XP     /     +%d SCRAP"),
        safeCount("IronYardRoundXP"), xp, safeCount("IronYardRoundScrap"))
    progressLabel.Text = rankInfo.maxed and L("RANK 1000  |  MAX RANK")
        or string.format(L("RANK %d  |  %d XP TO NEXT"), rankInfo.rank, rankInfo.toNext)
    local unlockedLevel = safeCount("IronYardRoundFinishUnlocked")
    if unlockedLevel > 1 and unlockedLevel <= level then
        local unlocked = OperatorFinishes.forLevel(unlockedLevel)
        if unlocked.level == unlockedLevel then
            progressLabel.Text = string.format(L("RANK %d  |  %s UNLOCKED"), rankInfo.rank, unlocked.name)
        end
    end
    progressLabel.Text ..= "   ·   " .. string.format(L("%d SCRAP"), safeCount("IronYardScrap"))
    saveLabel.Text = saveInfo.label
    saveLabel.TextColor3 = saveInfo.tone == "saved" and green
        or (saveInfo.tone == "pending" and amber or Color3.fromRGB(244, 154, 104))
    finishGoalLabel.Text = CareerReadout.finishGoal(careerStatus, xp, OperatorFinishes.nextUnlock(level), L)
    fill.Size = UDim2.fromScale(rankInfo.fraction, 1)
    local weekly, weeklyCount
    local kitStatus = player:GetAttribute("KitStatus")
    if kitStatus == "SAVED" or kitStatus == "STUDIO" then
        weekly, weeklyCount = OperatorKit.nextWeeklyGoal(player, os.time())
    end
    if weekly then
        finishGoalLabel.Text = string.format("%s · %d/%d", L(weekly.description), weeklyCount, weekly.target)
    end
    local objectives = Objectives.decode(player:GetAttribute(Objectives.ATTRIBUTE))
    local savedObjectives = Objectives.decode(player:GetAttribute(Objectives.SAVED_ATTRIBUTE))
    objectiveLabel.Text = Objectives.readout(objectives, L)
    if objectives and Objectives.completed(objectives) == 3 then
        objectiveLabel.Text ..= "   ·   SHIFT LEAD"
        if careerStatus == "STUDIO" then
            objectiveLabel.Text ..= L(" (SESSION)")
        elseif not (savedObjectives and savedObjectives.unlocked) then
            objectiveLabel.Text ..= L(" (PENDING)")
        end
    end

    local top = snapshot and snapshot.standings or standings()
    for i = 1, 3 do
        local row = top[i]
        if typeof(row) == "table" then
            local name = tostring(row.name or L("Operator"))
            if teams then name = L(name) end
            local limit = utf8.offset(name, 24)
            if limit then name = string.sub(name, 1, limit - 1) end
            local score = math.max(0, math.floor(tonumber(row.eliminations) or 0))
            local placement = math.max(1, math.floor(tonumber(row.rank) or i))
            if isGunGame and not row.bot then
                leaderboard[i].Text = string.format("%d     %s     ·     %s %s",
                    placement, name, L("STAGE"), GunGame.label(row.stage or 1))
            else
                leaderboard[i].Text = string.format("%d     %s     ·     %d %s",
                    placement, name, score, isDuel and L("ROUNDS") or L("ELIMS"))
            end
            leaderboard[i].TextColor3 = not row.bot and row.userId == (teamCaptain or player.UserId)
                and green or (i == 1 and amber or muted)
        else
            leaderboard[i].Text = string.format("%d     ---", i)
            leaderboard[i].TextColor3 = muted
        end
    end
    local dedicated = isDuel and Workspace:GetAttribute("IronYardDedicatedDuel") == true
    local travel = player:GetAttribute("IronYardDuelTravel")
    local required = Workspace:GetAttribute("IronYardDuelSize") == 4 and 4 or 2
    local hasOpponent = dedicated and participants == 2 and #Players:GetPlayers() == required
    local closing = dedicated and Workspace:GetAttribute("IronYardDuelExitStarted") == true
    leaderboard[3].Visible = not dedicated
    rematch.Visible = dedicated and myStanding ~= nil
    local canVote = hasOpponent and rematch.Visible and seconds > 0
        and not closing and travel ~= "RETURNING"
    local readyCount = Workspace:GetAttribute("IronYardDuelReadyCount") or 0
    renderRematch(canVote, closing, hasOpponent, readyCount, required)
    back.Visible = dedicated and myStanding ~= nil
    back.Interactable = travel ~= "RETURNING"
    back.Text = travel == "RETURNING" and L("RETURNING…") or L("BACK TO FFA")

    local build = typeof(BuildInfo.sourceSha) == "string"
        and #BuildInfo.sourceSha == 40 and BuildInfo.short or nil
    countdown.Text = string.format(isDuel and L("NEXT MATCH IN %ds")
        or L("NEXT ROUND IN %ds"), math.max(0, seconds))
        .. (build and ("   /   BUILD " .. build) or "")
    if dedicated then
        if travel == "FAILED" then
            countdown.Text = L("RETURN FAILED  /  TAP BACK TO FFA TO RETRY")
        elseif travel == "RETURNING" or seconds <= 0 then
            countdown.Text = L("CONNECTING…")
        elseif readyCount == required and not closing then
            countdown.Text = string.format(L("REMATCH IN %ds"), seconds)
        else
            countdown.Text = string.format(L("BACK TO FFA IN %ds"), seconds)
        end
    end
    root.Visible = true
    syncResultSelection()
end

local cameraConnection
local function reconnectCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateLayout)
    end
    updateLayout()
end
local cameraChangedConnection =
    Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(reconnectCamera)
reconnectCamera()

local attributeConnections = {}
table.insert(attributeConnections, UserInputService.LastInputTypeChanged:Connect(syncResultSelection))
table.insert(attributeConnections, playerGui:GetAttributeChangedSignal("IronYardSettingsOpen"):Connect(syncResultSelection))
table.insert(attributeConnections, playerGui:GetAttributeChangedSignal("IronYardPodiumActive"):Connect(render))
table.insert(attributeConnections, GuiService.MenuOpened:Connect(syncResultSelection))
table.insert(attributeConnections, GuiService.MenuClosed:Connect(syncResultSelection))
for _, attr in ipairs({
    "NeonMatchPhase", "NeonMatchWinner", "NeonMatchRound",
    "NeonMatchTimeLeft", "IronYardWinnerUserId", "IronYardStandings",
    "IronYardFinalStandings", "IronYardDedicatedDuel", "IronYardMatchMode",
    "IronYardDuelReadyCount", "IronYardDuelExitStarted", "IronYardDuelSize",
}) do
    table.insert(attributeConnections,
        Workspace:GetAttributeChangedSignal(attr):Connect(render))
end
for _, attr in ipairs({
    "KitLanguage", "IronYardLifetimeXP", "IronYardProgressLevel", "IronYardRoundXP", "IronYardRoundFinishUnlocked",
    "IronYardRoundScrap", "IronYardScrap",
    "IronYardSavedXP", "IronYardProgressStatus", "IronYardDuelReady", "IronYardDuelTravel", PracticeMode.ATTRIBUTE,
    Objectives.ATTRIBUTE, Objectives.SAVED_ATTRIBUTE, "IronYardMatchAccuracy",
    "KitStatus", "Recordweek", "RecordweekKills", "RecordweekWins", "RecordweekAccurate",
    "Recordbadge", "Recordchampion", "Recordsharpshooter",
}) do
    table.insert(attributeConnections,
        player:GetAttributeChangedSignal(attr):Connect(render))
end

Players.PlayerAdded:Connect(function() task.defer(render) end)
Players.PlayerRemoving:Connect(function() task.defer(render) end)

-- leaderstats and their values can arrive late or be replaced between
-- rounds. A new container must not leave old Value listeners subscribed.
local activeStats = nil
local statsAddedConnection = nil
local statsRemovedConnection = nil
local statConnections = {}
local statValues = {}

local function releaseStats()
    if statsAddedConnection then
        statsAddedConnection:Disconnect()
        statsAddedConnection = nil
    end
    if statsRemovedConnection then
        statsRemovedConnection:Disconnect()
        statsRemovedConnection = nil
    end
    for name, connection in pairs(statConnections) do
        connection:Disconnect()
        statConnections[name] = nil
    end
    table.clear(statValues)
    activeStats = nil
end

local function bindValue(value)
    if not activeStats or value.Parent ~= activeStats
        or not value:IsA("IntValue")
        or (value.Name ~= "Eliminations" and value.Name ~= "Deaths") then
        return
    end
    local name = value.Name
    if statValues[name] == value then return end
    if statConnections[name] then
        statConnections[name]:Disconnect()
        statConnections[name] = nil
    end
    statValues[name] = value
    statConnections[name] = value:GetPropertyChangedSignal("Value"):Connect(function()
        if activeStats == value.Parent and statValues[name] == value then
            render()
        end
    end)
    render()
end

local function bindStats(stats)
    if activeStats == stats then return end
    releaseStats()
    if stats.Parent ~= player then
        render()
        return
    end
    activeStats = stats
    statsAddedConnection = stats.ChildAdded:Connect(bindValue)
    statsRemovedConnection = stats.ChildRemoved:Connect(function(child)
        local name = child.Name
        if statValues[name] ~= child then return end
        if statConnections[name] then
            statConnections[name]:Disconnect()
            statConnections[name] = nil
        end
        statValues[name] = nil
        render()
    end)
    for _, value in ipairs(stats:GetChildren()) do
        bindValue(value)
    end
    render()
end

local playerStatsAdded = player.ChildAdded:Connect(function(child)
    if child.Name == "leaderstats" then bindStats(child) end
end)
local playerStatsRemoved = player.ChildRemoved:Connect(function(child)
    if child == activeStats then
        releaseStats()
        render()
    end
end)
local existingStats = player:FindFirstChild("leaderstats")
if existingStats then bindStats(existingStats) end

script.Destroying:Connect(function()
    playerStatsAdded:Disconnect()
    playerStatsRemoved:Disconnect()
    releaseStats()
    cameraChangedConnection:Disconnect()
    if cameraConnection then cameraConnection:Disconnect() end
    for _, connection in ipairs(attributeConnections) do
        connection:Disconnect()
    end
    table.clear(attributeConnections)
    gui:Destroy()
end)
render()
