-- IRON YARD / pure fairness rules for public mode requests.
-- A lone eligible human keeps the immediate solo behaviour; two or more
-- eligible humans must reach a strict majority before the server changes the
-- public mode for everybody. No Roblox API and no gameplay authority here.
local Policy = {}

Policy.MODES = { "FFA", "GUN_GAME" }
Policy.WINDOW = 45
Policy.MAX_VOTERS = 24

local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

local function validInteger(value)
    return finite(value) and value % 1 == 0
end

function Policy.isSupported(modeId)
    if type(modeId) ~= "string" then return false end
    for _, id in ipairs(Policy.MODES) do
        if id == modeId then return true end
    end
    return false
end

-- Strict majority of the current eligible humans, with a hard ceiling so a
-- malformed caller can never request an unbounded number of votes.
function Policy.required(voters)
    if not validInteger(voters) or voters < 1 then return nil end
    local total = math.min(Policy.MAX_VOTERS, voters)
    return math.floor(total / 2) + 1
end

function Policy.new()
    return { votes = {}, expiresAt = 0 }
end

function Policy.clear(state)
    if type(state) ~= "table" then return end
    if type(state.votes) == "table" then table.clear(state.votes) end
    state.votes = {}
    state.expiresAt = 0
end

-- Drops expired, malformed or departed votes before counting them, so a
-- player who left the server can never finish another player's vote.
local function collect(state, now, present)
    if type(state.votes) ~= "table" then state.votes = {} end
    local counts = {}
    for userId, vote in pairs(state.votes) do
        local keep = validInteger(userId) and type(vote) == "table"
            and Policy.isSupported(vote.mode) and finite(vote.at)
            and vote.at <= now and now - vote.at <= Policy.WINDOW
            and (present == nil or present(userId) == true)
        if keep then
            counts[vote.mode] = (counts[vote.mode] or 0) + 1
        else
            state.votes[userId] = nil
        end
    end
    return counts
end

-- Returns { status, mode?, count, needed }.
-- APPLY   : the server may switch to this mode now (all pending votes clear).
-- VOTE    : recorded, the strict majority is not reached yet.
-- CURRENT : the requested mode is already the active public mode.
-- INVALID : malformed request, nothing is stored.
function Policy.request(state, userId, modeId, voters, now, currentMode, present)
    local needed = Policy.required(voters)
    if type(state) ~= "table" or not validInteger(userId)
        or not Policy.isSupported(modeId) or not needed
        or not finite(now) or now < 0
        or type(state.votes) ~= "table" then
        return { status = "INVALID", count = 0, needed = needed or 0 }
    end
    if state.expiresAt > 0 and now >= state.expiresAt then
        Policy.clear(state)
    end
    local counts = collect(state, now, present)
    if currentMode == modeId then
        return { status = "CURRENT", mode = modeId,
            count = counts[modeId] or 0, needed = needed }
    end
    if needed <= 1 then
        Policy.clear(state)
        return { status = "APPLY", mode = modeId, count = 1, needed = 1 }
    end

    state.votes[userId] = { mode = modeId, at = now }
    -- The first pending request owns the window: repeating or adding a
    -- second vote never extends how long a stale request stays alive.
    if state.expiresAt <= now then state.expiresAt = now + Policy.WINDOW end
    counts = collect(state, now, present)
    local count = counts[modeId] or 0
    if count >= needed then
        Policy.clear(state)
        return { status = "APPLY", mode = modeId, count = count, needed = needed }
    end
    return { status = "VOTE", mode = modeId, count = count, needed = needed }
end

-- Leading pending request for the public HUD attribute, or nil.
function Policy.summary(state, now, voters, present)
    local needed = Policy.required(voters)
    if type(state) ~= "table" or not needed or not finite(now) or now < 0 then
        return nil
    end
    if state.expiresAt <= now then
        if next(state.votes) ~= nil or state.expiresAt ~= 0 then Policy.clear(state) end
        return nil
    end
    if needed <= 1 then
        if next(state.votes) ~= nil or state.expiresAt ~= 0 then Policy.clear(state) end
        return nil
    end
    local counts = collect(state, now, present)
    local bestMode, bestCount = nil, 0
    for _, id in ipairs(Policy.MODES) do
        local count = counts[id] or 0
        if count > bestCount then
            bestMode, bestCount = id, count
        end
    end
    if not bestMode then return nil end
    return bestMode, bestCount, needed
end

return Policy
