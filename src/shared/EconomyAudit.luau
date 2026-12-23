-- IRON YARD / pure economy pacing audit. No Roblox API, no server grants.
local SeasonPass = if script
    then require(script.Parent:WaitForChild("SeasonPass"))
    else require("./SeasonPass")
local ScrapRewards = if script
    then require(script.Parent:WaitForChild("ScrapRewards"))
    else require("./ScrapRewards")

local Audit = {}
Audit.ROUNDS_PER_SESSION = 4
Audit.SAMPLE = { match = 1, elimination = 6, headshot = 2, victory = 1 }

function Audit.roundScrap(eliminations, victory)
    local kills = tonumber(eliminations)
    if not kills or kills ~= kills then kills = 0 end
    return ScrapRewards.roundTotal(kills, victory == true, true)
end

function Audit.roundPassXP(events)
    return SeasonPass.xpForEvents(events or Audit.SAMPLE)
end

function Audit.sessionsToPass(events)
    local xp = Audit.roundPassXP(events)
    if type(xp) ~= "number" or xp <= 0 then return math.huge end
    local rounds = math.ceil(SeasonPass.MAX_TIER * SeasonPass.XP_PER_TIER / xp)
    return math.ceil(rounds / Audit.ROUNDS_PER_SESSION)
end

function Audit.sessionsToCrate(cost, eliminations, victory)
    local price = tonumber(cost)
    if not price or price ~= price or price <= 0 then return math.huge end
    local perSession = Audit.roundScrap(eliminations, victory) * Audit.ROUNDS_PER_SESSION
    if perSession <= 0 then return math.huge end
    return math.ceil(price / perSession)
end

return Audit
