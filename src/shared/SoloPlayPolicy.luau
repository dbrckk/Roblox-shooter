-- IRON YARD / pure solo-with-AI rules. No Roblox APIs.
local Policy = {}
Policy.PUBLIC_MODES = { "FFA", "GUN_GAME" }
Policy.SOLO_BOT_CAP = 3

local function validCount(n)
    return type(n) == "number" and n == n and n % 1 == 0 and n >= 0 and n < math.huge
end

function Policy.isSupported(modeId)
    for _, id in ipairs(Policy.PUBLIC_MODES) do
        if id == modeId then return true end
    end
    return false
end

function Policy.canRequest(modeId, eligibleHumans)
    return Policy.isSupported(modeId) and validCount(eligibleHumans) and eligibleHumans >= 1
end

function Policy.botTarget(humans, maxCombatants, maxBots)
    if not validCount(humans) or not validCount(maxCombatants) or not validCount(maxBots) or humans == 0 then
        return 0
    end
    local fill = math.min(maxBots, math.max(0, maxCombatants - humans))
    if humans == 1 then return math.min(fill, Policy.SOLO_BOT_CAP) end
    return fill
end

function Policy.isSoloRound(humans, hasDuel, dedicated)
    return humans == 1 and hasDuel ~= true and dedicated ~= true
end

function Policy.labelKey(humans, botTarget)
    if humans == 1 and type(botTarget) == "number" and botTarget > 0 then return "SOLO" end
    return nil
end

return Policy
