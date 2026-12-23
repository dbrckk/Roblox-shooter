-- IRON YARD / daily and weekly contracts. Pure definitions; ProfileLedger
-- validates every claim server-side.
local Contracts = {}
Contracts.dailyPool = {
    { id = "daily_kills", metric = "elimination", target = 10, reward = 60, passXP = 40, label = { en = "ELIMINATIONS", fr = "ÉLIMINATIONS" } },
    { id = "daily_headshots", metric = "headshot", target = 3, reward = 80, passXP = 40, label = { en = "HEADSHOTS", fr = "TIRS À LA TÊTE" } },
    { id = "daily_matches", metric = "match", target = 2, reward = 50, passXP = 30, label = { en = "MATCHES PLAYED", fr = "PARTIES JOUÉES" } },
    { id = "daily_win", metric = "victory", target = 1, reward = 70, passXP = 50, label = { en = "VICTORIES", fr = "VICTOIRES" } },
    { id = "daily_kills_20", metric = "elimination", target = 20, reward = 100, passXP = 70, label = { en = "ELIMINATIONS", fr = "ÉLIMINATIONS" } },
    { id = "daily_matches_3", metric = "match", target = 3, reward = 70, passXP = 40, label = { en = "MATCHES PLAYED", fr = "PARTIES JOUÉES" } },
}
Contracts.weeklyPool = {
    { id = "weekly_kills", metric = "elimination", target = 60, reward = 250, passXP = 200, label = { en = "ELIMINATIONS", fr = "ÉLIMINATIONS" } },
    { id = "weekly_headshots", metric = "headshot", target = 15, reward = 250, passXP = 200, label = { en = "HEADSHOTS", fr = "TIRS À LA TÊTE" } },
    { id = "weekly_matches", metric = "match", target = 12, reward = 200, passXP = 150, label = { en = "MATCHES PLAYED", fr = "PARTIES JOUÉES" } },
    { id = "weekly_wins", metric = "victory", target = 5, reward = 300, passXP = 200, label = { en = "VICTORIES", fr = "VICTOIRES" } },
    { id = "weekly_kills_80", metric = "elimination", target = 80, reward = 350, passXP = 250, label = { en = "ELIMINATIONS", fr = "ÉLIMINATIONS" } },
    { id = "weekly_matches_16", metric = "match", target = 16, reward = 250, passXP = 200, label = { en = "MATCHES PLAYED", fr = "PARTIES JOUÉES" } },
}
Contracts.metrics = { elimination = true, headshot = true, match = true, victory = true }
Contracts.COUNT = 3
Contracts.ById = {}
for _, period in ipairs({ "daily", "weekly" }) do
    for _, def in ipairs(Contracts[period .. "Pool"]) do
        assert(not Contracts.ById[def.id], "id de contrat dupliqué " .. def.id)
        assert(Contracts.metrics[def.metric] and def.target > 0 and def.reward > 0 and def.passXP > 0)
        def.period = period
        Contracts.ById[def.id] = def
    end
end

function Contracts.day(unix) return math.floor(unix / 86400) end
function Contracts.week(unix) return math.floor((unix + 3 * 86400) / 604800) end
function Contracts.get(id) return type(id) == "string" and Contracts.ById[id] or nil end

function Contracts.label(id, language)
    local def = Contracts.get(id)
    if not def then return nil end
    if language == "FR" then return def.label.fr end
    return def.label.en
end

local function rotate(pool, index, count)
    local picked, used = {}, {}
    for step = 0, count - 1 do
        local i = (index + step * 2) % #pool + 1
        while used[i] do i = i % #pool + 1 end
        used[i] = true
        table.insert(picked, pool[i].id)
    end
    return picked
end

function Contracts.forDay(day)
    if type(day) ~= "number" then return {} end
    return rotate(Contracts.dailyPool, math.floor(day) * 5, Contracts.COUNT)
end

function Contracts.forWeek(week)
    if type(week) ~= "number" then return {} end
    return rotate(Contracts.weeklyPool, math.floor(week) * 3, Contracts.COUNT)
end

return Contracts
