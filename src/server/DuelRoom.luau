-- Public lobbies pair consenting players, then hand them to a Roblox
-- reserved server of this same place. Only the server-side roster admits
-- players at the destination. Transfer data only correlates failure events.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Queue = require(Shared:WaitForChild("DuelQueue"))
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))

local Room = {}
Room.isLocal = RunService:IsStudio()
Room.isDedicated = not Room.isLocal and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0

local ROSTER_TTL = 120
local TRAVEL_TIMEOUT = 40
local TRAVEL_RETRY_DELAY = 1.5
local ARRIVAL_TIMEOUT = 40
local INVITE_TIMEOUT = 30
local REINVITE_DELAY = 30
local entries, order, pending, admitted = {}, {}, {}, {}
local reinviteAfter = {}
local leaving = {}
local returnOnly = {}
local closing = false
local expected
local started = false
local arrivalDeadline
local rosterArrived = false
local rosterStore
local invitationSequence = 0

local function setState(player, state)
    if player.Parent == Players then player:SetAttribute("IronYardDuelTravel", state) end
end

local function clearRequest(player)
    entries[player] = nil
    local index = table.find(order, player)
    if index then table.remove(order, index) end
    if player.Parent == Players then
        player:SetAttribute("IronYardRatedSearch",false)
        player:SetAttribute("IronYardDuelSearchStartedAt", nil)
        player:SetAttribute("IronYardDuelOutgoingInvite", nil)
        player:SetAttribute("IronYardDuelTeammate", nil)
        player:SetAttribute("IronYardDuelReady", false)
    end
end

local function leaveTeam(player, state)
    local entry = entries[player]
    local teammate = entry and entry.teammate
    clearRequest(player)
    if teammate and entries[teammate] and entries[teammate].teammate == player then
        clearRequest(teammate)
        setState(teammate, state)
    end
end

local function queueTeam(first, second, now)
    for _, player in ipairs({first, second}) do clearRequest(player) end
    for _, player in ipairs({first, second}) do
        local teammate = player == first and second or first
        entries[player] = { teammate = teammate, captain = first, startedAt = now }
        table.insert(order, player)
        player:SetAttribute("IronYardDuelTeammate", teammate.UserId)
        player:SetAttribute("IronYardDuelSearchStartedAt", now)
        player:SetAttribute("IronYardDuelReady", true)
        setState(player, "TEAM_SEARCHING")
    end
end

local function finishTransfer(player, transfer, state)
    if pending[player] ~= transfer then return end
    pending[player] = nil
    setState(player, state)
end

local function beginTransfer(group, state)
    local transfer = {
        group = group,
        publicGroup = state == "RETURNING" and #group > 1,
        attempts = {},
        retries = {},
    }
    for _, player in ipairs(group) do
        pending[player] = transfer
        setState(player, state)
    end
    task.delay(TRAVEL_TIMEOUT, function()
        for _, player in ipairs(group) do finishTransfer(player, transfer, "FAILED") end
    end)
    return transfer
end

local teleport

local function transferFailed(player, transfer, attempt, serverInstanceId)
    if pending[player] ~= transfer or transfer.attempts[player] ~= attempt then return end
    transfer.attempts[player] = nil
    if transfer.retries[player] then
        finishTransfer(player, transfer, "FAILED")
        return
    end
    transfer.retries[player] = true
    task.delay(TRAVEL_RETRY_DELAY, function()
        if pending[player] == transfer and player.Parent == Players then
            teleport({ player }, transfer, serverInstanceId)
        end
    end)
end

teleport = function(group, transfer, serverInstanceId)
    -- Each TeleportAsync call has its own identity, even for a retry to
    -- the same room. A delayed failure from the previous call is stale.
    local attempt = HttpService:GenerateGUID(false)
    for _, player in ipairs(group) do transfer.attempts[player] = attempt end
    local options = Instance.new("TeleportOptions")
    if transfer.code then
        options.ReservedServerAccessCode = transfer.code
    elseif serverInstanceId then
        options.ServerInstanceId = serverInstanceId
    end
    options:SetTeleportData({ ironYardTransfer = attempt })
    local ok = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, group, options)
    if not ok then
        for _, player in ipairs(group) do
            transferFailed(player, transfer, attempt)
        end
    end
end

local function clearClosedInvitations(now, departingPlayer)
    for index = #order, 1, -1 do
        local player = order[index]
        local entry = entries[player]
        local target = entry.target
        if not target then continue end

        local state
        if now >= entry.expires then
            state = "INVITE_EXPIRED"
        elseif target == departingPlayer or target.Parent ~= Players then
            state = "INVITE_TARGET_LEFT"
        elseif pending[target] or PracticeMode.active(target) or (entries[target] and entries[target].teammate) then
            state = "INVITE_TARGET_BUSY"
        else
            continue
        end
        clearRequest(player)
        setState(player, state)
    end
end

local function publishInvitations()
    local now = Workspace:GetServerTimeNow()
    local invitations = {}
    for _, player in ipairs(order) do
        local entry = entries[player]
        local target = entry.target
        if target and player.Parent == Players and entry.expires > now
            and not invitations[target] and not pending[target] and not PracticeMode.active(target) then
            invitations[target] = entry.invitation
        end
    end
    for _, player in ipairs(Players:GetPlayers()) do
        local incoming = invitations[player]
        if player:GetAttribute("IronYardDuelInvitation") ~= incoming then
            player:SetAttribute("IronYardDuelInvitation", incoming)
        end
    end
end

local function reserve(group)
    local rated = #group==2 and entries[group[1]] and entries[group[1]].rated and entries[group[2]] and entries[group[2]].rated
    local ids = {}
    for index, player in ipairs(group) do
        ids[index] = player.UserId
        clearRequest(player)
    end
    local transfer = beginTransfer(group, "CONNECTING")
    clearClosedInvitations(Workspace:GetServerTimeNow())
    publishInvitations()
    local function groupIntact()
        for _, player in ipairs(group) do
            if pending[player] ~= transfer or player.Parent ~= Players then return false end
        end
        return true
    end
    task.spawn(function()
        local ok, code = pcall(function()
            local reservedCode, serverId = TeleportService:ReserveServerAsync(game.PlaceId)
            if not groupIntact() then return nil end
            local saved = rosterStore:SetAsync(serverId, rated and {ids=ids,rated=true} or ids, ROSTER_TTL)
            if saved ~= true then return nil end
            return reservedCode
        end)
        if not ok or not code or not groupIntact() then
            for _, player in ipairs(group) do finishTransfer(player, transfer, "FAILED") end
            return
        end
        transfer.code = code
        teleport(group, transfer)
    end)
end

local function publishReinviteDeadlines(sender)
    local recipients = reinviteAfter[sender.UserId]
    local deadlines
    if recipients then
        deadlines = {}
        for recipientId, deadline in pairs(recipients) do
            deadlines[tostring(recipientId)] = deadline
        end
    end
    sender:SetAttribute("IronYardDuelReinviteDeadlines", deadlines and HttpService:JSONEncode(deadlines) or nil)
    if not recipients and sender:GetAttribute("IronYardDuelTravel") == "INVITE_COOLDOWN" then
        setState(sender, "")
    end
end

local function delayReinvite(sender, recipientId)
    local senderId = sender.UserId
    local recipients = reinviteAfter[senderId]
    if not recipients then
        recipients = {}
        reinviteAfter[senderId] = recipients
    end
    local expires = Workspace:GetServerTimeNow() + REINVITE_DELAY
    recipients[recipientId] = expires
    publishReinviteDeadlines(sender)
    task.delay(REINVITE_DELAY, function()
        if recipients[recipientId] ~= expires then return end
        recipients[recipientId] = nil
        if next(recipients) == nil then
            reinviteAfter[senderId] = nil
        end
        local currentSender = Players:GetPlayerByUserId(senderId)
        if currentSender then publishReinviteDeadlines(currentSender) end
    end)
end

function Room.request(player, enabled, target, invitation, teamInvite, rated)
    if pending[player] or player.Parent ~= Players or PracticeMode.active(player) then return end
    if entries[player] and entries[player].connecting then return end
    if teamInvite ~= nil and (teamInvite ~= true or not enabled or target == nil or invitation ~= nil) then return end
    if invitation ~= nil and (target == nil or typeof(invitation) ~= "string") then return end
    if not enabled and invitation == nil then
        leaveTeam(player, "TEAM_CANCELLED")
        setState(player, "")
        return
    end
    if entries[player] and (entries[player].teammate or entries[player].rated) then return end
    local opponent
    if target ~= nil then
        if typeof(target) ~= "number" or target <= 0 or target >= 2^53 or target % 1 ~= 0 then return end
        opponent = Players:GetPlayerByUserId(target)
        if invitation ~= nil then
            local entry = opponent and entries[opponent]
            if entry and entry.target == player and not pending[opponent]
                and opponent.Parent == Players and Workspace:GetServerTimeNow() < entry.expires
                and not PracticeMode.active(opponent) and entry.invitation == invitation then
                if enabled then
                    if entry.teamInvite then
                        queueTeam(opponent, player, Workspace:GetServerTimeNow())
                        clearClosedInvitations(Workspace:GetServerTimeNow())
                        publishInvitations()
                    else
                        reserve({opponent, player})
                    end
                else
                    delayReinvite(opponent, player.UserId)
                    clearRequest(opponent)
                    setState(opponent, "INVITE_DECLINED")
                    publishInvitations()
                end
            end
            return
        end
        local recipients = reinviteAfter[player.UserId]
        local expires = recipients and recipients[target]
        if expires and Workspace:GetServerTimeNow() < expires then
            -- A blocked invitation leaves an existing search or request intact.
            if not entries[player] then setState(player, "INVITE_COOLDOWN") end
            return
        end
        if not opponent or opponent == player or pending[opponent] or PracticeMode.active(opponent)
            or (entries[opponent] and entries[opponent].teammate) then
            clearRequest(player)
            setState(player, "UNAVAILABLE")
            return
        end
    end
    local previous = entries[player]
    local now = Workspace:GetServerTimeNow()
    if opponent and previous and previous.target == opponent and previous.teamInvite == teamInvite and now < previous.expires then
        return
    end
    if not previous then table.insert(order, player) end
    local entry = { target = opponent, teamInvite = teamInvite, rated = rated }
    player:SetAttribute("IronYardRatedSearch",rated==true)
    local outgoingInvite
    if opponent then
        invitationSequence += 1
        local expiryMillis = math.floor((now + INVITE_TIMEOUT) * 1000)
        entry.expires = expiryMillis / 1000
        -- Publish the identity and deadline together so the HUD never mixes two invitations.
        entry.invitation = string.format("%d:%d:%.0f", player.UserId, invitationSequence, expiryMillis)
        outgoingInvite = string.format("%d:%.0f", opponent.UserId, expiryMillis)
        if teamInvite then
            entry.invitation ..= ":2"
            outgoingInvite ..= ":2"
        end
        player:SetAttribute("IronYardDuelSearchStartedAt", nil)
    elseif not previous or previous.target then
        player:SetAttribute("IronYardDuelSearchStartedAt", now)
    end
    entries[player] = entry
    player:SetAttribute("IronYardDuelOutgoingInvite", outgoingInvite)
    player:SetAttribute("IronYardDuelReady", true)
    setState(player, opponent and "INVITED" or "SEARCHING")
end

function Room.match()
    clearClosedInvitations(Workspace:GetServerTimeNow())
    local function available(player)
        return player.Parent == Players and not pending[player] and not PracticeMode.active(player)
            and not (entries[player] and entries[player].connecting)
    end
    local first, second = Queue.pair(entries, order, available)
    if first then reserve({first, second}) end

    local a
    for _, player in ipairs(order) do
        local entry = entries[player]
        if entry.captain == player and available(player) and available(entry.teammate) then
            if a then
                local now = Workspace:GetServerTimeNow()
                print(string.format("[IRON YARD] 2v2 matched; team queue seconds %.1f / %.1f",
                    now - entries[a].startedAt, now - entry.startedAt))
                -- The roster alternates teams A, B, A, B through every rematch.
                reserve({a, player, entries[a].teammate, entry.teammate})
                break
            end
            a = player
        end
    end
    publishInvitations()
end

function Room.players()
    if not Room.isDedicated then return Players:GetPlayers() end
    local group = {}
    if not expected then return group end
    for _, id in ipairs(expected) do
        local player = admitted[id]
        if player and player.Parent == Players then table.insert(group, player) end
    end
    return group
end

function Room.combatantCount()
    if not Room.isDedicated then return #Players:GetPlayers() end
    local count = 0
    for _, player in pairs(admitted) do
        if player.Parent == Players then count += 1 end
    end
    return count
end

function Room.requiredPlayers()
    return expected and #expected or 2
end

function Room.arrivalSecondsLeft()
    if rosterArrived or not arrivalDeadline then return nil end
    return math.max(0, math.ceil(arrivalDeadline - os.clock()))
end

local function canReturnToFfa(player, retryRequested)
    return player.Parent == Players and not pending[player] and (not leaving[player] or retryRequested)
        and (admitted[player.UserId] == player or returnOnly[player])
end

local function sendToFfa(group)
    if #group == 0 then return end
    for _, player in ipairs(group) do
        leaving[player] = true
        if admitted[player.UserId] == player and not closing then
            -- A verified participant's departure permanently closes the rematch.
            closing = true
            Workspace:SetAttribute("IronYardDuelExitStarted", true)
        end
        player:SetAttribute("IronYardDuelReady", false)
    end
    local transfer = beginTransfer(group, "RETURNING")
    task.spawn(teleport, group, transfer)
end

function Room.returnToFfa(player, retryRequested)
    if Room.isDedicated and canReturnToFfa(player, retryRequested) then
        sendToFfa({ player })
    end
end

function Room.returnPlayersToFfa(players)
    if not Room.isDedicated then return end
    local group = {}
    for _, player in ipairs(players) do
        if canReturnToFfa(player) then table.insert(group, player) end
    end
    sendToFfa(group)
end

function Room.isClosing()
    return closing
end

local function validRoster(roster)
    if type(roster) ~= "table" or (#roster ~= 2 and #roster ~= 4) then return false end
    local seen = {}
    for index = 1, #roster do
        local id = roster[index]
        if type(id) ~= "number" or not (id > 0 and id < 2^53 and id % 1 == 0)
            or seen[id] then return false end
        seen[id] = true
    end
    return true
end

local function admit(player)
    local expires = os.clock() + 12
    while player.Parent == Players and not expected and os.clock() < expires do
        local ok, roster = pcall(rosterStore.GetAsync, rosterStore, game.PrivateServerId)
        if not expected and ok and type(roster)=="table" and roster.rated==true and validRoster(roster.ids) and #roster.ids==2 then
            expected=roster.ids
            Room.rated=true
            Workspace:SetAttribute("IronYardRatedRoom",true)
        elseif not expected and ok and validRoster(roster) then expected = roster end
        if not expected then task.wait(1) end
    end
    if player.Parent ~= Players then return end
    if not expected then
        -- A roster outage permits a public return without admitting anyone to combat.
        returnOnly[player] = true
        Room.returnToFfa(player)
        return
    end
    if not table.find(expected, player.UserId) then
        player:Kick("Unable to verify this duel room. Rejoin IRON YARD to play FFA.")
        return
    end
    admitted[player.UserId] = player
    if closing then
        Room.returnToFfa(player)
        return
    end
    local now = os.clock()
    arrivalDeadline = arrivalDeadline or now + ARRIVAL_TIMEOUT
    if now < arrivalDeadline and Room.combatantCount() == #expected then
        rosterArrived = true
    end
end

function Room.start()
    if started or Room.isLocal then return end
    started = true
    rosterStore = MemoryStoreService:GetHashMap("IronYardDuelRoomsV1")
    if Room.isDedicated then
        Players.PlayerAdded:Connect(admit)
        for _, player in ipairs(Players:GetPlayers()) do task.spawn(admit, player) end
    else
        Players.PlayerAdded:Connect(function(player)
            if reinviteAfter[player.UserId] then publishReinviteDeadlines(player) end
        end)
    end
    Players.PlayerRemoving:Connect(function(player)
        leaveTeam(player, "TEAM_PARTNER_LEFT")
        local transfer = pending[player]
        pending[player] = nil
        leaving[player] = nil
        returnOnly[player] = nil
        if not Room.isDedicated then
            -- Once teleport is dispatched, departure can be a successful transfer.
            if transfer and not transfer.code then
                for _, partner in ipairs(transfer.group) do
                    finishTransfer(partner, transfer, "DUEL_PARTNER_LEFT")
                end
            end
            clearClosedInvitations(Workspace:GetServerTimeNow(), player)
            publishInvitations()
        end
        if admitted[player.UserId] == player then
            admitted[player.UserId] = nil
            rosterArrived = false
        end
    end)
    TeleportService.TeleportInitFailed:Connect(function(player, _, _, placeId, options)
        local transfer = pending[player]
        if not transfer or not options or placeId ~= game.PlaceId then return end
        local attempt = transfer.attempts[player]
        if not attempt then return end
        local data = options:GetTeleportData()
        if type(data) ~= "table" or data.ironYardTransfer ~= attempt then return end
        -- A failed member of a public group can retry the server Roblox chose.
        local serverInstanceId = transfer.publicGroup and options.ServerInstanceId
        transferFailed(player, transfer, attempt, type(serverInstanceId) == "string"
            and serverInstanceId ~= "" and serverInstanceId or nil)
    end)
end


-- Local pairs have priority for the first eight seconds. Poll off the
-- match scheduler, batching all eligible parties of one size per server.
function Room.startExchange(policy)
    if Room.isLocal or Room.isDedicated or game.JobId=="" or Room.exchanging then return end
    Room.exchanging=true
    local store=MemoryStoreService:GetHashMap("IronYardExchangeV2")
    local previous={}
    local function poll(size)
        local now=Workspace:GetServerTimeNow()
        local tickets,groups={},{}
        for _,p in ipairs(order) do
            local entry=entries[p]
            if not entry or entry.target or entry.teamInvite or pending[p] or PracticeMode.active(p) then continue end
            if size==2 and entry.captain~=p or size~=2 and entry.teammate then continue end
            if (size==3)~=(entry.rated==true) then continue end
            if now-(p:GetAttribute("IronYardDuelSearchStartedAt") or now)<8 then continue end
            local group={p}
            if size==2 then table.insert(group,entry.teammate) end
            local ids={}
            for _,member in ipairs(group) do table.insert(ids,member.UserId) end
            entry.ticket=entry.ticket or HttpService:GenerateGUID(false)
            groups[entry.ticket]={group=group,entry=entry,ticket=entry.ticket}
            table.insert(tickets,{key=entry.ticket,ids=ids})
        end
        if #tickets==0 and not previous[size] then return end
        local channel="parties-"..size
        local function valid(localParty)
            local group=localParty.group
            if entries[group[1]]~=localParty.entry or localParty.ticket~=localParty.entry.ticket then return false end
            for _,member in ipairs(group) do
                if member.Parent~=Players or pending[member] or PracticeMode.active(member)
                    or not entries[member] or (#group==2 and entries[member].captain~=group[1]) then return false end
            end
            return true
        end
        local function connecting(party,enabled)
            if enabled and not party.entry.connecting then
                -- A failed MemoryStore request can leave the outcome unknown.
                -- Outlive both 18s leases, then invalidate late responses.
                party.entry.lock=party
                task.delay(TRAVEL_TIMEOUT,function()
                    if valid(party) and party.entry.lock==party then
                        connecting(party,false)
                        party.entry.ticket=nil
                    end
                end)
            elseif not enabled then
                party.entry.lock=nil
            end
            for _,member in ipairs(party.group) do
                local entry=entries[member]
                if entry.connecting==enabled then continue end
                entry.connecting=enabled
                setState(member,enabled and "CONNECTING" or entry.teammate and "TEAM_SEARCHING" or "SEARCHING")
            end
        end
        local board=store:UpdateAsync(channel,function(old)
            local active={}
            for _,ticket in ipairs(tickets) do
                local party=groups[ticket.key]
                if not valid(party) then continue end
                local row=old and old[ticket.key]
                if row and row.offer then connecting(party,true) end
                table.insert(active,ticket)
            end
            return policy.step(old,game.JobId,active,Workspace:GetServerTimeNow())
        end,60)
        previous[size]=#tickets>0
        for key,party in pairs(groups) do
            if not valid(party) then continue end
            local row=board[key]
            if party.entry.connecting and not (row and row.offer) then connecting(party,false) end
            if not row then continue end
            local ids=policy.roster(board,key,Workspace:GetServerTimeNow())
            if ids then
                local peer=row.peer
                local code,id=TeleportService:ReserveServerAsync(game.PlaceId)
                if not valid(party) or not rosterStore:SetAsync(id,size==3 and {ids=ids,rated=true} or ids,ROSTER_TTL) then continue end
                if not valid(party) then continue end
                connecting(party,true)
                local committed=store:UpdateAsync(channel,function(latest)
                    if not valid(party) or not policy.roster(latest,key,Workspace:GetServerTimeNow())
                        or latest[key].peer~=peer then return nil end
                    for _,token in ipairs({key,peer}) do
                        latest[token].offer=code
                        latest[token].expires=Workspace:GetServerTimeNow()+18
                    end
                    return latest
                end,60)
                row=committed and committed[key]
                if not row and valid(party) then connecting(party,false) end
            end
            if row and row.code and row.expires>Workspace:GetServerTimeNow() and valid(party) then
                local group=party.group
                for _,member in ipairs(group) do clearRequest(member) end
                local transfer=beginTransfer(group,"CONNECTING")
                transfer.code=row.code
                task.spawn(teleport,group,transfer)
            end
        end
    end
    for size=1,3 do
        task.spawn(function()
            while true do
                task.wait(3)
                local ok=pcall(poll,size)
                if not ok then task.wait(6) end
            end
        end)
    end
end

return Room
