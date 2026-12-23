-- IRON YARD / ranked leaderboard formatting. Pure: no Roblox services.
local LeaderboardPolicy = {}
LeaderboardPolicy.MAX_ENTRIES = 100
LeaderboardPolicy.MAX_ELO = 10000

function LeaderboardPolicy.canPublish(data, season)
    if type(data) ~= "table" or data.season ~= season then return false end
    if type(data.games) ~= "number" or data.games ~= data.games or data.games < 1 then return false end
    if type(data.elo) ~= "number" or data.elo ~= data.elo then return false end
    if data.elo < 0 or data.elo > LeaderboardPolicy.MAX_ELO then return false end
    return true
end

function LeaderboardPolicy.format(entries, limit)
    local max = math.clamp(tonumber(limit) or 10, 1, LeaderboardPolicy.MAX_ENTRIES)
    local rows = {}
    if type(entries) ~= "table" then return rows end
    for _, entry in ipairs(entries) do
        if type(entry) == "table" and type(entry.userId) == "number"
            and entry.userId > 0 and entry.userId % 1 == 0
            and type(entry.value) == "number" and entry.value == entry.value
            and entry.value >= 0 and entry.value <= LeaderboardPolicy.MAX_ELO then
            table.insert(rows, { userId = entry.userId, elo = math.floor(entry.value + 0.5) })
        end
    end
    table.sort(rows, function(a, b)
        if a.elo ~= b.elo then return a.elo > b.elo end
        return a.userId < b.userId
    end)
    local out = {}
    for i = 1, math.min(max, #rows) do
        out[i] = { rank = i, userId = rows[i].userId, elo = rows[i].elo }
    end
    return out
end

function LeaderboardPolicy.displayName(name, userId)
    if type(name) == "string" and #name > 0 and #name <= 30 then return name end
    return "OPERATOR " .. tostring(userId or 0)
end

return LeaderboardPolicy
