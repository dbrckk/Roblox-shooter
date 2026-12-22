-- IRON YARD / pure versus-intro policy for duel preparation.
-- Presentation only: names and scores already come from server attributes.
local DuelIntroPolicy = {}

DuelIntroPolicy.DURATION = 1.8
DuelIntroPolicy.MAX_NAME = 18

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function validId(value)
    return finite(value) and value ~= 0 and value % 1 == 0 and math.abs(value) < 2^53
end

function DuelIntroPolicy.cleanName(value, fallback)
    if type(value) ~= "string" then return fallback end
    local name = string.gsub(value, "%c", " ")
    name = string.gsub(name, "%s+", " ")
    name = string.gsub(name, "^%s*(.-)%s*$", "%1")
    if name == "" then return fallback end
    if #name > DuelIntroPolicy.MAX_NAME then
        name = string.sub(name, 1, DuelIntroPolicy.MAX_NAME)
        name = string.gsub(name, "%s+$", "")
    end
    return name
end

-- The intro belongs to the short DUEL_PREP window only. Menus, practice and
-- missing participants keep the existing preparation HUD unobstructed.
function DuelIntroPolicy.shouldShow(phase, mode, practiceActive, menuOpen, idA, idB, resolvedBouts)
    if phase ~= "DUEL_PREP" or mode ~= "DUEL" then return false end
    if practiceActive == true or menuOpen == true or (resolvedBouts or 0) > 0 then return false end
    return validId(idA) and validId(idB) and idA ~= idB
end

function DuelIntroPolicy.teamLabel(primary, secondary)
    local first = DuelIntroPolicy.cleanName(primary, "OPERATOR")
    local second = DuelIntroPolicy.cleanName(secondary, nil)
    if not second or second == first then return first end
    return first .. " + " .. second
end

function DuelIntroPolicy.scoreLabel(scoreA, scoreB)
    local a = finite(scoreA) and math.max(0, math.floor(scoreA)) or 0
    local b = finite(scoreB) and math.max(0, math.floor(scoreB)) or 0
    return string.format("%d  :  %d", a, b)
end

function DuelIntroPolicy.matchPoint(scoreA, scoreB, limit)
    local target = finite(limit) and math.max(1, math.floor(limit)) or 5
    local a = finite(scoreA) and math.max(0, math.floor(scoreA)) or 0
    local b = finite(scoreB) and math.max(0, math.floor(scoreB)) or 0
    return a == target - 1 or b == target - 1
end

function DuelIntroPolicy.subtitle(teamSize, bout, limit, translate)
    local teams = teamSize == 4 and "2V2" or "1V1"
    local round = finite(bout) and math.max(0, math.floor(bout)) or 0
    local target = finite(limit) and math.max(1, math.floor(limit)) or 5
    local template = "%s  /  BOUT %d  /  FIRST TO %d"
    return string.format(translate and translate(template) or template, teams, round, target)
end

return DuelIntroPolicy
