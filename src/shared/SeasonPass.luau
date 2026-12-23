-- IRON YARD / free seasonal track (Yard Pass). Cosmetic-only rewards.
local SeasonPass = {}
SeasonPass.SEASON_SECONDS = 90 * 86400
SeasonPass.XP_PER_TIER = 100
SeasonPass.MAX_TIER = 30

function SeasonPass.season(unix)
    if type(unix) ~= "number" or unix ~= unix or unix < 0 then return 0 end
    return math.floor(unix / SeasonPass.SEASON_SECONDS)
end

function SeasonPass.tierFor(xp)
    if type(xp) ~= "number" or xp ~= xp or xp <= 0 then return 0 end
    return math.clamp(math.floor(xp / SeasonPass.XP_PER_TIER), 0, SeasonPass.MAX_TIER)
end

function SeasonPass.xpForEvents(events)
    if type(events) ~= "table" then return 0 end
    local function part(key, cap, weight)
        local value = events[key]
        if type(value) ~= "number" or value ~= value or value <= 0 then return 0 end
        return math.min(math.floor(value), cap) * weight
    end
    return math.clamp(part("match", 10, 30) + part("elimination", 60, 20)
        + part("headshot", 30, 15) + part("victory", 10, 80), 0, 1500)
end

local rewards = {}
for tier = 1, SeasonPass.MAX_TIER do
    rewards[tier] = { kind = "scrap", amount = 50 + math.floor(tier / 10) * 50 }
end
for tier, reward in pairs({
    [5] = { kind = "item", itemId = "Wrap_Hazard" },
    [10] = { kind = "item", itemId = "Charm_Tag" },
    [15] = { kind = "item", itemId = "Wrap_Crimson" },
    [20] = { kind = "item", itemId = "Finisher_Stamp" },
    [25] = { kind = "item", itemId = "Wrap_Gilded" },
    [30] = { kind = "item", itemId = "Charm_Crown" },
}) do rewards[tier] = reward end

function SeasonPass.reward(tier)
    if type(tier) ~= "number" or tier ~= tier then return nil end
    return rewards[tier]
end

return SeasonPass
