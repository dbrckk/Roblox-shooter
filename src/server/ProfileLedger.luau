-- IRON YARD / pure profile state machine: SCRAP, cosmetics, missions, pass.
-- Safe to replay inside UpdateAsync: every operation carries a GUID id.
local function shared(name)
    if script then
        return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild(name))
    end
    return require("../shared/" .. name)
end
local Cosmetics = shared("Cosmetics")
local Shop = shared("Shop")
local Cases = shared("Cases")
local Contracts = shared("Contracts")
local SeasonPass = shared("SeasonPass")

local Ledger = {}
Ledger.MAX_SCRAP = 9007199254740991
Ledger.MAX_PASS_XP = 10000000
Ledger.MAX_OPS = 32
Ledger.MAX_CREDIT = 5000

local function safeInt(value, max)
    return type(value) == "number" and value == value and value >= 0
        and value < (max or Ledger.MAX_SCRAP) and value % 1 == 0
end

local function newMissions()
    return { day = -1, week = -1, daily = {}, weekly = {}, claimedDaily = {}, claimedWeekly = {} }
end

local function newPass() return { season = -1, xp = 0, claimed = {} } end

function Ledger.new()
    local equipped = {}
    for _, slot in ipairs(Cosmetics.Slots) do equipped[slot] = Cosmetics.Defaults[slot] end
    return { schema = 1, scrap = 0, owned = {}, equipped = equipped,
        missions = newMissions(), pass = newPass(), recent = {} }
end

local function copy(state)
    local out = { schema = 1, scrap = state.scrap, owned = {}, equipped = {},
        missions = newMissions(), pass = newPass(), recent = {} }
    for id, flag in pairs(state.owned) do out.owned[id] = flag end
    for slot, id in pairs(state.equipped) do out.equipped[slot] = id end
    local m, tm = state.missions, out.missions
    tm.day, tm.week = m.day, m.week
    for id, value in pairs(m.daily) do tm.daily[id] = value end
    for id, value in pairs(m.weekly) do tm.weekly[id] = value end
    for id, flag in pairs(m.claimedDaily) do tm.claimedDaily[id] = flag end
    for id, flag in pairs(m.claimedWeekly) do tm.claimedWeekly[id] = flag end
    local p, tp = state.pass, out.pass
    tp.season, tp.xp = p.season, p.xp
    for tier, flag in pairs(p.claimed) do tp.claimed[tier] = flag end
    for i, id in ipairs(state.recent) do out.recent[i] = id end
    return out
end

local function cleanProgress(raw, period)
    local out = {}
    if type(raw) ~= "table" then return out end
    for id, value in pairs(raw) do
        local def = Contracts.get(id)
        if def and def.period == period and safeInt(value, def.target + 1) then out[id] = value end
    end
    return out
end

local function cleanClaimed(raw, period)
    local out = {}
    if type(raw) ~= "table" then return out end
    for id, flag in pairs(raw) do
        local def = Contracts.get(id)
        if flag == true and def and def.period == period then out[id] = true end
    end
    return out
end

function Ledger.normalize(raw)
    if raw == nil then return Ledger.new() end
    assert(type(raw) == "table" and raw.schema == 1, "Unsupported profile version")
    local state = Ledger.new()
    state.scrap = safeInt(raw.scrap) and raw.scrap or 0
    if type(raw.owned) == "table" then
        for id, flag in pairs(raw.owned) do
            local item = Cosmetics.get(id)
            if flag == true and item and not Cosmetics.isDefault(id) then state.owned[id] = true end
        end
    end
    if type(raw.equipped) == "table" then
        for _, slot in ipairs(Cosmetics.Slots) do
            local item = Cosmetics.get(raw.equipped[slot])
            if item and item.slot == slot and Cosmetics.owned(state, item.id) then
                state.equipped[slot] = item.id
            end
        end
    end
    if type(raw.missions) == "table" then
        local m = raw.missions
        state.missions.day = safeInt(m.day, 100000000) and m.day or -1
        state.missions.week = safeInt(m.week, 100000000) and m.week or -1
        state.missions.daily = cleanProgress(m.daily, "daily")
        state.missions.weekly = cleanProgress(m.weekly, "weekly")
        state.missions.claimedDaily = cleanClaimed(m.claimedDaily, "daily")
        state.missions.claimedWeekly = cleanClaimed(m.claimedWeekly, "weekly")
    end
    if type(raw.pass) == "table" then
        local p = raw.pass
        state.pass.season = safeInt(p.season, 100000000) and p.season or -1
        state.pass.xp = safeInt(p.xp, Ledger.MAX_PASS_XP) and p.xp or 0
        if type(p.claimed) == "table" then
            for tier, flag in pairs(p.claimed) do
                if flag == true and safeInt(tier, SeasonPass.MAX_TIER + 1)
                    and tier >= 1 and tier <= SeasonPass.MAX_TIER then
                    state.pass.claimed[tier] = true
                end
            end
        end
    end
    if type(raw.recent) == "table" then
        for _, id in ipairs(raw.recent) do
            if type(id) == "string" and #id >= 8 and #id <= 40 and #state.recent < Ledger.MAX_OPS then
                table.insert(state.recent, id)
            end
        end
    end
    return state
end

local function rotate(state, now)
    local day, week = Contracts.day(now), Contracts.week(now)
    local m = state.missions
    if m.day ~= day then m.day, m.daily, m.claimedDaily = day, {}, {} end
    if m.week ~= week then m.week, m.weekly, m.claimedWeekly = week, {}, {} end
    local season = SeasonPass.season(now)
    if state.pass.season ~= season then
        state.pass.season, state.pass.xp, state.pass.claimed = season, 0, {}
    end
end

local METRICS = Contracts.metrics
local function readEvents(raw)
    local events, total = {}, 0
    if type(raw) ~= "table" then return events, 0, raw == nil end
    for metric, amount in pairs(raw) do
        if not METRICS[metric] or not safeInt(amount, 1001) then return events, 0, false end
        events[metric] = amount
        total += amount
    end
    if total > 4000 then return events, 0, false end
    return events, total, true
end

local function applyEvents(state, events)
    for _, list in ipairs({ { Contracts.forDay(state.missions.day), state.missions.daily },
        { Contracts.forWeek(state.missions.week), state.missions.weekly } }) do
        for _, id in ipairs(list[1]) do
            local def = Contracts.get(id)
            local amount = events[def.metric]
            if amount and amount > 0 then
                local current = list[2][id] or 0
                list[2][id] = math.min(def.target, current + amount)
            end
        end
    end
    local xp = SeasonPass.xpForEvents(events)
    state.pass.xp = math.min(Ledger.MAX_PASS_XP, state.pass.xp + xp)
end

local function remember(state, id)
    table.insert(state.recent, 1, id)
    while #state.recent > Ledger.MAX_OPS do table.remove(state.recent) end
end

function Ledger.apply(previous, op)
    local prior = previous or Ledger.new()
    if type(op) ~= "table" or type(op.kind) ~= "string" then
        return copy(prior), { ok = false, reason = "INVALID" }
    end
    if op.id ~= nil and (type(op.id) ~= "string" or #op.id < 8 or #op.id > 40) then
        return copy(prior), { ok = false, reason = "INVALID" }
    end
    if op.id and table.find(prior.recent, op.id) then
        return copy(prior), { ok = true, duplicateOp = true, itemId = op.itemId, scrap = prior.scrap }
    end
    local now = op.now
    if type(now) ~= "number" or now ~= now or now < 0 or now >= 1e12 then
        return copy(prior), { ok = false, reason = "INVALID" }
    end
    now = math.floor(now)
    local credit = op.credit or 0
    if not safeInt(credit, Ledger.MAX_CREDIT + 1) then
        return copy(prior), { ok = false, reason = "INVALID" }
    end
    local events, _, validEvents = readEvents(op.events)
    if not validEvents then return copy(prior), { ok = false, reason = "INVALID" } end
    local state = copy(prior)
    if not safeInt(state.scrap + credit) then return copy(prior), { ok = false, reason = "INVALID" } end
    state.scrap += credit
    rotate(state, now)
    applyEvents(state, events)
    local result
    local kind = op.kind
    if kind == "Sync" then
        result = { ok = true }
    elseif kind == "Credit" then
        if not safeInt(op.amount, Ledger.MAX_CREDIT + 1) or op.amount < 1
            or not safeInt(state.scrap + op.amount) then
            return copy(prior), { ok = false, reason = "INVALID" }
        end
        state.scrap += op.amount
        result = { ok = true, amount = op.amount }
    elseif kind == "Buy" then
        local item = Cosmetics.get(op.itemId)
        local price = item and Shop.priceFor(item.id, now)
        if not item or not price then
            result = { ok = false, reason = "UNAVAILABLE" }
        elseif Cosmetics.owned(state, item.id) then
            result = { ok = false, reason = "OWNED" }
        elseif state.scrap < price then
            result = { ok = false, reason = "SCRAP" }
        else
            state.scrap -= price
            state.owned[item.id] = true
            result = { ok = true, itemId = item.id, price = price }
        end
    elseif kind == "Equip" then
        local item = Cosmetics.get(op.itemId)
        if not item or item.slot ~= op.slot then
            result = { ok = false, reason = "INVALID" }
        elseif not Cosmetics.owned(state, item.id) then
            result = { ok = false, reason = "LOCKED" }
        else
            state.equipped[item.slot] = item.id
            result = { ok = true, slot = item.slot, itemId = item.id }
        end
    elseif kind == "OpenCase" then
        local def = Cases.get(op.caseId)
        local picked = def and Cases.pick(def.id, op.roll)
        if not def or not picked then
            result = { ok = false, reason = "UNAVAILABLE" }
        elseif state.scrap < def.price then
            result = { ok = false, reason = "SCRAP" }
        else
            state.scrap -= def.price
            if state.owned[picked] then
                state.scrap += def.refund
                result = { ok = true, duplicate = true, itemId = picked, refund = def.refund }
            else
                state.owned[picked] = true
                result = { ok = true, duplicate = false, itemId = picked }
            end
        end
    elseif kind == "ClaimMission" then
        local period = op.period
        local claimed, progress, list
        if period == "daily" then
            claimed, progress, list = state.missions.claimedDaily, state.missions.daily,
                Contracts.forDay(state.missions.day)
        elseif period == "weekly" then
            claimed, progress, list = state.missions.claimedWeekly, state.missions.weekly,
                Contracts.forWeek(state.missions.week)
        end
        local def = Contracts.get(op.missionId)
        if not claimed or not def or def.period ~= period or not table.find(list, op.missionId) then
            result = { ok = false, reason = "UNAVAILABLE" }
        elseif claimed[op.missionId] then
            result = { ok = false, reason = "OWNED" }
        elseif (progress[op.missionId] or 0) < def.target then
            result = { ok = false, reason = "LOCKED" }
        elseif not safeInt(state.scrap + def.reward)
            or not safeInt(state.pass.xp + def.passXP, Ledger.MAX_PASS_XP) then
            result = { ok = false, reason = "INVALID" }
        else
            claimed[op.missionId] = true
            state.scrap += def.reward
            state.pass.xp += def.passXP
            result = { ok = true, missionId = op.missionId, reward = def.reward, passXP = def.passXP }
        end
    elseif kind == "ClaimPassTier" then
        local tier = op.tier
        if not safeInt(tier, SeasonPass.MAX_TIER + 1) or tier < 1 or tier > SeasonPass.MAX_TIER then
            return copy(prior), { ok = false, reason = "INVALID" }
        end
        local reward = SeasonPass.reward(tier)
        if not reward then
            result = { ok = false, reason = "UNAVAILABLE" }
        elseif state.pass.claimed[tier] then
            result = { ok = false, reason = "OWNED" }
        elseif SeasonPass.tierFor(state.pass.xp) < tier then
            result = { ok = false, reason = "LOCKED" }
        else
            state.pass.claimed[tier] = true
            if reward.kind == "scrap" then
                if not safeInt(state.scrap + reward.amount) then
                    return copy(prior), { ok = false, reason = "INVALID" }
                end
                state.scrap += reward.amount
                result = { ok = true, tier = tier, scrap = reward.amount }
            elseif reward.kind == "item" and Cosmetics.get(reward.itemId) then
                result = { ok = true, tier = tier, itemId = reward.itemId }
                if Cosmetics.owned(state, reward.itemId) then
                    if not safeInt(state.scrap + 100) then
                        return copy(prior), { ok = false, reason = "INVALID" }
                    end
                    state.scrap += 100
                    result.duplicate = true
                    result.scrap = 100
                else
                    state.owned[reward.itemId] = true
                end
            else
                result = { ok = false, reason = "UNAVAILABLE" }
            end
        end
    else
        result = { ok = false, reason = "INVALID" }
    end
    if not result.ok then return copy(prior), result end
    result.scrap = state.scrap
    result.credit = credit
    if op.id then remember(state, op.id) end
    return state, result
end

return Ledger
