-- IRON YARD / pure combat medal labels.
-- Presentation only: the server still owns eliminations, streaks and XP.
local CombatMedalPolicy = {}

local function safeCount(value)
    if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
        return 0
    end
    return math.max(0, math.floor(value))
end

-- firstBlood is granted once per round by the server. It outranks the
-- generic elimination label but never invents extra XP or a new score rule.
function CombatMedalPolicy.medal(chain, streak, headshot, firstBlood)
    local chainCount = safeCount(chain)
    local streakCount = safeCount(streak)
    if firstBlood == true then return "FIRST BLOOD" end
    if chainCount >= 4 then return "MULTI-KILL" end
    if chainCount == 3 then return "TRIPLE KILL" end
    if chainCount == 2 then return "DOUBLE KILL" end
    if streakCount >= 10 then return "UNSTOPPABLE" end
    if streakCount >= 7 then return "DOMINATING" end
    if streakCount >= 5 then return "RAMPAGE" end
    if streakCount >= 3 then return "ON A ROLL" end
    if headshot == true then return "HEADSHOT" end
    return "ELIMINATION"
end

return CombatMedalPolicy
