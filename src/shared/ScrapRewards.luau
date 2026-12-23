-- IRON YARD / SCRAP amounts granted per round event. Pure data, server owns grants.
local ScrapRewards = {}
ScrapRewards.Elimination = 5
ScrapRewards.Victory = 40
ScrapRewards.Completion = 10

function ScrapRewards.roundTotal(eliminations, victory, completed)
    local kills = tonumber(eliminations) or 0
    if kills ~= kills or kills < 0 then kills = 0 end
    kills = math.floor(kills)
    local total = kills * ScrapRewards.Elimination
    if victory == true then total += ScrapRewards.Victory end
    if completed == true then total += ScrapRewards.Completion end
    return total
end

function ScrapRewards.format(earned, balance)
    local gain = math.max(0, math.floor(tonumber(earned) or 0))
    local wallet = math.max(0, math.floor(tonumber(balance) or 0))
    return string.format("+%d SCRAP  ·  %d SCRAP", gain, wallet)
end

return ScrapRewards
