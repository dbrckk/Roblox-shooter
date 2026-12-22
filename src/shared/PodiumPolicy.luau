-- IRON YARD / pure end-of-match podium presentation policy.
-- The server owns the frozen final standings; this module only validates and
-- shapes the top three rows. No Roblox API, no score authority.
local PodiumPolicy = {}

PodiumPolicy.MAX_ENTRIES = 3
PodiumPolicy.DURATION = 3.4
PodiumPolicy.MAX_NAME = 20
PodiumPolicy.MAX_STAT = 999999

-- Bar heights are keyed by competition rank so a tied first place shares the
-- winner height instead of inventing a private tie-break.
local HEIGHTS = { 150, 112, 86 }
local ACCENTS = {
    { 233, 185, 104 },
    { 154, 168, 162 },
    { 176, 132, 98 },
}

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function safeCount(value)
    local amount = tonumber(value)
    if not finite(amount) or amount < 0 then return 0 end
    return math.min(math.floor(amount), PodiumPolicy.MAX_STAT)
end

local function safeUserId(value)
    if not finite(value) or value == 0 or value % 1 ~= 0 then return 0 end
    return value
end

local function cleanName(value)
    if type(value) ~= "string" then return nil end
    local name = string.gsub(value, "%c", " ")
    name = string.gsub(name, "%s+", " ")
    name = string.gsub(name, "^%s*(.-)%s*$", "%1")
    if name == "" then return nil end
    if #name > PodiumPolicy.MAX_NAME then
        name = string.sub(name, 1, PodiumPolicy.MAX_NAME)
        name = string.gsub(name, "%s+$", "")
    end
    return name
end

-- Only a completed FFA round has a podium: duels keep their own results card
-- and the practice range never owns a competitive ranking.
function PodiumPolicy.shouldShow(phase, practiceActive, matchMode, entryCount)
    return phase == "RESULTS" and practiceActive ~= true and matchMode ~= "DUEL"
        and type(entryCount) == "number" and entryCount > 0
end

function PodiumPolicy.entries(decoded, localUserId)
    local rows = {}
    if type(decoded) ~= "table" then return rows end
    local ownId = safeUserId(localUserId)
    for _, entry in ipairs(decoded) do
        if #rows >= PodiumPolicy.MAX_ENTRIES then break end
        if type(entry) == "table" then
            local name = cleanName(entry.name)
            if name then
                local rank = tonumber(entry.rank)
                if not finite(rank) or rank < 1 or rank % 1 ~= 0 then
                    rank = #rows + 1
                end
                rank = math.min(rank, PodiumPolicy.MAX_ENTRIES)
                local bot = entry.bot == true
                local userId = (not bot) and safeUserId(entry.userId) or 0
                local members = entry.members
                local own = not bot and ownId ~= 0 and userId == ownId
                if not own and not bot and ownId ~= 0 and type(members) == "table" then
                    for _, member in ipairs(members) do
                        if safeUserId(member) == ownId then own = true break end
                    end
                end
                rows[#rows + 1] = {
                    name = name,
                    kills = safeCount(entry.eliminations),
                    bot = bot,
                    own = own,
                    place = rank,
                    height = HEIGHTS[rank] or HEIGHTS[3],
                    accent = ACCENTS[rank] or ACCENTS[3],
                }
            end
        end
    end
    return rows
end

return PodiumPolicy
