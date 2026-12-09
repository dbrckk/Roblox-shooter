-- IRON YARD: pure scoreboard visibility and row normalisation.
-- No Roblox service, no remotes, no scoring authority. The server publishes
-- the roster; this module only decides whether the client may show it and
-- turns untrusted JSON into safe, bounded display rows.
local ScoreboardPolicy = {}

ScoreboardPolicy.MAX_ROWS = 20
ScoreboardPolicy.MAX_NAME_LENGTH = 22
ScoreboardPolicy.MAX_STAT = 999999

local VISIBLE_PHASES = {
    COUNTDOWN = true,
    LIVE = true,
    RESULTS = true,
    DUEL_PREP = true,
    DUEL_BREAK = true,
}

-- Full board eligibility. The caller still decides whether the board is
-- held open; this only answers "may it be shown at all?".
function ScoreboardPolicy.visible(phase, briefingOpen, practiceActive, settingsOpen)
    if briefingOpen or practiceActive or settingsOpen then return false end
    return type(phase) == "string" and VISIBLE_PHASES[phase] == true
end

local function finiteInteger(value)
    if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
        return nil
    end
    if value % 1 ~= 0 then return nil end
    return value
end

local function safeCount(value)
    local amount = tonumber(value)
    if type(amount) ~= "number" or amount ~= amount or amount < 0
        or amount == math.huge then
        return 0
    end
    amount = math.floor(amount)
    if amount > ScoreboardPolicy.MAX_STAT then return ScoreboardPolicy.MAX_STAT end
    return amount
end

local function safeRank(value, fallback)
    local rank = tonumber(value)
    if type(rank) ~= "number" or rank ~= rank or rank < 1
        or rank == math.huge then
        return fallback
    end
    return math.clamp(math.floor(rank), 1, ScoreboardPolicy.MAX_ROWS)
end

local function safeUserId(value)
    local userId = finiteInteger(value)
    if not userId or userId == 0 then return 0 end
    return userId
end

-- 2v2 rows are published once per team: keep up to two verified member ids so
-- both teammates see their own row highlighted. Bots never carry members.
local function safeMembers(value, bot)
    local members = {}
    if bot or type(value) ~= "table" then return members end
    for _, rawId in ipairs(value) do
        local id = safeUserId(rawId)
        if id ~= 0 and not table.find(members, id) and #members < 2 then
            members[#members + 1] = id
        end
    end
    return members
end

-- Trim/collapse whitespace and bound to a readable UTF-8 length without
-- cutting a multibyte character in half.
local function safeName(value)
    local name = type(value) == "string" and value or "OPERATOR"
    name = name:gsub("%s+", " ")
    name = name:match("^%s*(.-)%s*$") or ""
    if name == "" then name = "OPERATOR" end
    local length = utf8.len(name)
    if length and length > ScoreboardPolicy.MAX_NAME_LENGTH then
        local boundary = utf8.offset(name, ScoreboardPolicy.MAX_NAME_LENGTH + 1)
        name = boundary and name:sub(1, boundary - 1)
            or name:sub(1, ScoreboardPolicy.MAX_NAME_LENGTH)
    elseif not length then
        name = name:sub(1, ScoreboardPolicy.MAX_NAME_LENGTH)
    end
    return name
end

-- Accepts an already decoded JSON value (or anything else) and returns at
-- most MAX_ROWS safe rows in the exact order received. Invalid entries are
-- dropped; malformed fields are neutralised, never trusted.
function ScoreboardPolicy.rows(decoded, localUserId)
    local rows = {}
    if type(decoded) ~= "table" then return rows end
    local ownId = safeUserId(localUserId)
    for _, entry in ipairs(decoded) do
        if #rows >= ScoreboardPolicy.MAX_ROWS then break end
        if type(entry) == "table" then
            local bot = entry.bot == true
            local userId = (not bot) and safeUserId(entry.userId) or 0
            local members = safeMembers(entry.members, bot)
            local own = not bot and ownId ~= 0
                and (userId == ownId or table.find(members, ownId) ~= nil)
            rows[#rows + 1] = {
                rank = safeRank(entry.rank, #rows + 1),
                name = safeName(entry.name),
                kills = safeCount(entry.eliminations),
                deaths = safeCount(entry.deaths),
                bot = bot,
                own = own or false,
                userId = userId,
                members = members,
            }
        end
    end
    return rows
end

-- Short, stable labels for the board subtitle. Corrupt values fall back to
-- the standard rule rather than producing a misleading limit.
function ScoreboardPolicy.modeLabel(matchMode, teamSize)
    if matchMode == "DUEL" then
        local teams = tonumber(teamSize)
        if teams == 4 then return "2V2 DUEL" end
        return "1V1 DUEL"
    elseif matchMode == "FFA" then
        return "FREE FOR ALL"
    end
    return "MATCH"
end

function ScoreboardPolicy.limitLabel(mode, limit)
    local amount = tonumber(limit)
    if type(amount) ~= "number" or amount ~= amount or amount < 1
        or amount == math.huge then
        amount = mode == "DUEL" and 5 or 15
    else
        amount = math.floor(amount)
    end
    return "FIRST TO " .. tostring(amount)
        .. (mode == "DUEL" and " ROUNDS" or " ELIMS")
end

return ScoreboardPolicy
