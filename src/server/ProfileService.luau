-- IRON YARD / durable player profile: SCRAP, cosmetics, contracts, pass.
-- Server only. Every mutation is re-validated inside UpdateAsync.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Contracts = require(Shared:WaitForChild("Contracts"))
local SeasonPass = require(Shared:WaitForChild("SeasonPass"))
local ProfileLedger = require(script.Parent:WaitForChild("ProfileLedger"))
local RemoteGuard = require(script.Parent:WaitForChild("RemoteGuard"))

local ProfileService = {}
local STORE_NAME = "IronYard_Profile_v1"
local AUTOSAVE_SECONDS = 12
local FLUSH_DELAY = 4
local MAX_CREDIT_OP = 5000
local store
local sessions = {}
local started = false

local function keyFor(player) return "player_" .. tostring(player.UserId) end

local function setNotice(player, code)
    if player.Parent == Players then player:SetAttribute("IronYardProfileNotice", code) end
end

local function publish(player, session)
    if player.Parent ~= Players then return end
    local state = session.state
    player:SetAttribute("IronYardScrap", state.scrap + session.pending)
    player:SetAttribute("IronYardOwned", Cosmetics.encodeOwned(state.owned))
    for _, slot in ipairs(Cosmetics.Slots) do
        player:SetAttribute("IronYard" .. slot, Cosmetics.equipped(state, slot).id)
    end
    player:SetAttribute("IronYardProfileStatus", session.status)
    local now = os.time()
    local live = {}
    for _, id in ipairs(Contracts.forDay(Contracts.day(now))) do live[id] = true end
    for _, id in ipairs(Contracts.forWeek(Contracts.week(now))) do live[id] = true end
    for id in pairs(Contracts.ById) do
        if not live[id] then
            player:SetAttribute("IronYardMission_" .. id, nil)
            player:SetAttribute("IronYardMissionClaimed_" .. id, nil)
        end
    end
    local m = state.missions
    for id in pairs(live) do
        player:SetAttribute("IronYardMission_" .. id, m.daily[id] or m.weekly[id] or 0)
        local claimed = (m.claimedDaily[id] or m.claimedWeekly[id]) == true
        player:SetAttribute("IronYardMissionClaimed_" .. id, claimed or nil)
    end
    local p = state.pass
    local claimedTiers = {}
    for tier in pairs(p.claimed) do table.insert(claimedTiers, tostring(tier)) end
    table.sort(claimedTiers)
    player:SetAttribute("IronYardPassTier", SeasonPass.tierFor(p.xp))
    player:SetAttribute("IronYardPassXP", p.xp)
    player:SetAttribute("IronYardPassClaimed", table.concat(claimedTiers, ","))
    player:SetAttribute("IronYardMissionDay", Contracts.day(now))
end

local function outcomeMessage(outcome, label)
    if not outcome.ok then
        if outcome.reason == "SCRAP" then return "NOT ENOUGH SCRAP" end
        if outcome.reason == "OWNED" then return "ALREADY OWNED" end
        if outcome.reason == "LOCKED" then return "LOCKED" end
        return "ITEM UNAVAILABLE"
    end
    if label == "equip" then return "EQUIPPED" end
    if label == "case" then
        if outcome.duplicate then return "DUPLICATE · REFUND" end
        return "CASE OPENED"
    end
    if label == "claim" then return "CONTRACT CLAIMED" end
    if label == "pass" then
        if outcome.duplicate then return "DUPLICATE · REFUND" end
        if outcome.scrap then return "PASS REWARD CLAIMED" end
        return "PASS REWARD CLAIMED"
    end
    return "PURCHASED"
end

local function publishCaseOutcome(player, outcome)
    if not outcome or not outcome.ok or outcome.duplicateOp or not outcome.itemId then return end
    if player.Parent ~= Players then return end
    player:SetAttribute("IronYardLastCaseItem", outcome.itemId)
    player:SetAttribute("IronYardLastCaseDuplicate", outcome.duplicate == true or nil)
end

local function subtractApplied(session, appliedCredit, appliedEvents)
    session.pending = math.max(0, session.pending - appliedCredit)
    if appliedEvents then
        for metric, amount in pairs(appliedEvents) do
            session.events[metric] = math.max(0, (session.events[metric] or 0) - amount)
            if session.events[metric] == 0 then session.events[metric] = nil end
        end
    end
end

local function write(player, session, payload, appliedCredit, appliedEvents, label)
    if session.busy then setNotice(player, "PROFILE BUSY · RETRY") return end
    session.busy = true
    if not store then
        local nextState, outcome = ProfileLedger.apply(session.state, payload)
        if outcome.ok then
            session.state = nextState
            subtractApplied(session, appliedCredit, appliedEvents)
        end
        session.busy = false
        publish(player, session)
        if label == "case" then publishCaseOutcome(player, outcome) end
        if label then setNotice(player, outcomeMessage(outcome, label)) end
        return
    end
    local lastOutcome, nextState
    local ok, err = pcall(function()
        return store:UpdateAsync(keyFor(player), function(previous)
            local base = ProfileLedger.normalize(previous)
            local candidate, outcome = ProfileLedger.apply(base, payload)
            lastOutcome, nextState = outcome, candidate
            if not outcome.ok or outcome.duplicateOp then return previous end
            return candidate
        end)
    end)
    session.busy = false
    if ok and lastOutcome and lastOutcome.ok then
        session.status = "ONLINE"
        session.wrote = true
        if not lastOutcome.duplicateOp and nextState then session.state = nextState end
        subtractApplied(session, appliedCredit, appliedEvents)
        publish(player, session)
        if label == "case" then publishCaseOutcome(player, lastOutcome) end
        if label then setNotice(player, outcomeMessage(lastOutcome, label)) end
    else
        session.status = "RETRYING"
        publish(player, session)
        setNotice(player, "PROFILE SAVE NOT CONFIRMED · RETRY")
        warn("[IRON YARD] Profile write failed: "
            .. tostring(err or lastOutcome and lastOutcome.reason))
    end
end

local function flush(player, session)
    if session.busy or session.closing or session.status == "LOADING" or session.status == "CORRUPT" then return end
    local events = next(session.events) and table.clone(session.events) or nil
    if session.pending <= 0 and not events then return end
    local amount = math.min(session.pending, MAX_CREDIT_OP)
    local payload = { kind = "Sync", id = HttpService:GenerateGUID(false), now = os.time(),
        credit = amount, events = events }
    write(player, session, payload, amount, events)
end

local function mutate(player, session, op, label)
    if session.busy then setNotice(player, "PROFILE BUSY · RETRY") return end
    if session.status == "LOADING" or session.status == "CORRUPT" then return end
    local credit = op.kind == "Credit" and 0 or math.min(session.pending, MAX_CREDIT_OP)
    local events = next(session.events) and table.clone(session.events) or nil
    local payload = { kind = op.kind, id = HttpService:GenerateGUID(false), now = os.time(),
        credit = credit, events = events }
    for key, value in pairs(op) do
        if key ~= "kind" and key ~= "credit" and key ~= "events" and key ~= "now" then payload[key] = value end
    end
    local appliedCredit = op.kind == "Credit" and op.amount or credit
    write(player, session, payload, appliedCredit, events, label)
end

local function scheduleFlush(player, session)
    if session.flushQueued then return end
    session.flushQueued = true
    task.delay(FLUSH_DELAY, function()
        session.flushQueued = false
        if sessions[player] == session then flush(player, session) end
    end)
end

function ProfileService.credit(player, amount)
    local session = sessions[player]
    if not session or session.closing then return false end
    if type(amount) ~= "number" or amount ~= amount or amount < 1
        or amount > MAX_CREDIT_OP or amount % 1 ~= 0 then return false end
    session.pending += amount
    publish(player, session)
    scheduleFlush(player, session)
    return true
end

function ProfileService.track(player, metric, amount)
    local session = sessions[player]
    if not session or session.closing or not Contracts.metrics[metric] then return false end
    amount = amount or 1
    if type(amount) ~= "number" or amount ~= amount or amount < 1 or amount % 1 ~= 0 then return false end
    session.events[metric] = math.min(1000, (session.events[metric] or 0) + amount)
    scheduleFlush(player, session)
    return true
end

local function load(player, session)
    if not store then
        session.status = RunService:IsStudio() and "STUDIO" or "UNAVAILABLE"
        publish(player, session)
        return
    end
    local attempt = 0
    while sessions[player] == session and not session.closing do
        attempt += 1
        local ok, raw = pcall(function() return store:GetAsync(keyFor(player)) end)
        if ok then
            local okNormalize, normalized = pcall(ProfileLedger.normalize, raw)
            if okNormalize then
                -- A successful mutation already returned an authoritative
                -- record; a late load must not roll back fresher state.
                if not session.wrote then session.state = normalized end
                session.status = "ONLINE"
            else
                session.status = "CORRUPT"
                warn("[IRON YARD] Profile record corrupt, not overwritten: " .. tostring(normalized))
            end
            publish(player, session)
            return
        end
        session.status = "RETRYING"
        publish(player, session)
        warn("[IRON YARD] Profile load failed: " .. tostring(raw))
        if attempt >= 3 then return end
        task.wait(2 * attempt)
    end
end

function ProfileService.start()
    if started then return end
    started = true
    if not RunService:IsStudio() and game.GameId ~= 0 then
        local ok, result = pcall(function() return DataStoreService:GetDataStore(STORE_NAME) end)
        if ok then store = result else warn("[IRON YARD] Profile store unavailable: " .. tostring(result)) end
    end
    local function join(player)
        if sessions[player] then return end
        local session = { state = ProfileLedger.new(), pending = 0, events = {},
            busy = false, closing = false, flushQueued = false, wrote = false, status = "LOADING" }
        sessions[player] = session
        publish(player, session)
        task.spawn(load, player, session)
    end
    Players.PlayerAdded:Connect(join)
    for _, player in ipairs(Players:GetPlayers()) do join(player) end
    Players.PlayerRemoving:Connect(function(player)
        local session = sessions[player]
        if not session then return end
        session.closing = true
        local deadline = os.clock() + 8
        while session.busy and os.clock() < deadline do task.wait(0.1) end
        local remaining = session.pending
        local events = next(session.events) and table.clone(session.events) or nil
        sessions[player] = nil
        if store and (remaining > 0 or events) and session.status ~= "CORRUPT" then
            local payload = { kind = "Sync", id = HttpService:GenerateGUID(false), now = os.time(),
                credit = math.min(remaining, MAX_CREDIT_OP), events = events }
            local ok, err = pcall(function()
                store:UpdateAsync(keyFor(player), function(previous)
                    local candidate, outcome = ProfileLedger.apply(ProfileLedger.normalize(previous), payload)
                    if not outcome.ok then return previous end
                    return candidate
                end)
            end)
            if not ok then warn("[IRON YARD] Profile final flush failed: " .. tostring(err)) end
        end
    end)
    task.spawn(function()
        while true do
            task.wait(AUTOSAVE_SECONDS)
            for player, session in pairs(sessions) do
                if player.Parent == Players and not session.closing and not session.busy
                    and (session.pending > 0 or next(session.events)) then
                    task.spawn(flush, player, session)
                end
            end
        end
    end)
    game:BindToClose(function()
        local deadline = os.clock() + 24
        for player, session in pairs(sessions) do
            if (session.pending > 0 or next(session.events)) and not session.busy then
                task.spawn(flush, player, session)
            end
        end
        while os.clock() < deadline do
            local pending = false
            for _, session in pairs(sessions) do
                if session.busy or session.pending > 0 or next(session.events) then pending = true break end
            end
            if not pending then break end
            task.wait(0.1)
        end
    end)
    local remote = Instance.new("RemoteEvent")
    remote.Name = "IronYardProfileAction"
    remote.OnServerEvent:Connect(function(player, action, a, b)
        if not RemoteGuard.allow(player, "ProfileAction") then return end
        local session = sessions[player]
        if not session then return end
        if action == "buy" and type(a) == "string" then
            mutate(player, session, { kind = "Buy", itemId = a }, "buy")
        elseif action == "equip" and type(a) == "string" and type(b) == "string" then
            mutate(player, session, { kind = "Equip", slot = a, itemId = b }, "equip")
        elseif action == "open" and type(a) == "string" then
            mutate(player, session, { kind = "OpenCase", caseId = a,
                roll = Random.new():NextNumber(0, 1) }, "case")
        elseif action == "claim" and (a == "daily" or a == "weekly") and type(b) == "string" then
            mutate(player, session, { kind = "ClaimMission", period = a, missionId = b }, "claim")
        elseif action == "pass" and type(a) == "number" and a % 1 == 0 then
            mutate(player, session, { kind = "ClaimPassTier", tier = a }, "pass")
        end
    end)
    remote.Parent = ReplicatedStorage
end

return ProfileService
