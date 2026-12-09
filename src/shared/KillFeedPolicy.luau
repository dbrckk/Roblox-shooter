-- IRON YARD / pure, defensive kill-feed presentation policy.
-- The server owns attribution; this module only validates and formats the
-- replicated row so a malformed packet can never grow the HUD or inject text.
local KillFeedPolicy = {}

KillFeedPolicy.MAX_NAME = 18

-- Compact in-world names. Anything else is shown as a neutral tag instead of
-- echoing an arbitrary client/server string back into the interface.
local WEAPON_LABELS = {
    AssaultRifle = "AR-24",
    Pistol = "PISTOL",
    Shotgun = "B-8",
    Sniper = "SNIPER",
    Knife = "KNIFE",
    VX = "VX",
}

local ROLE_ACCENT = {
    KILL = { 126, 174, 131 },
    DEATH = { 204, 112, 101 },
    NEUTRAL = { 185, 181, 156 },
}
KillFeedPolicy.HEADSHOT_ACCENT = { 255, 178, 92 }

local function validUserId(value)
    return type(value) == "number" and value == value and value ~= 0
        and math.abs(value) < math.huge and value % 1 == 0
end

-- Collapse every whitespace/control run and bound the visible length. Names
-- are already display strings; this keeps a single row readable on mobile.
local function cleanName(value)
    if type(value) ~= "string" then return nil end
    local cleaned = string.gsub(value, "%c", " ")
    cleaned = string.gsub(cleaned, "%s+", " ")
    cleaned = string.gsub(cleaned, "^%s*(.-)%s*$", "%1")
    if cleaned == "" then return nil end
    if #cleaned > KillFeedPolicy.MAX_NAME then
        cleaned = string.sub(cleaned, 1, KillFeedPolicy.MAX_NAME)
        cleaned = string.gsub(cleaned, "%s+$", "")
    end
    return cleaned
end

function KillFeedPolicy.weaponLabel(weaponId)
    if type(weaponId) == "string" and WEAPON_LABELS[weaponId] then
        return WEAPON_LABELS[weaponId]
    end
    return "WEAPON"
end

function KillFeedPolicy.role(info, localUserId)
    if type(info) ~= "table" or not validUserId(localUserId) then return "NEUTRAL" end
    -- Judge each side independently: killing a bot is still a local kill, and
    -- being killed by a bot is still a local death. A bot side can never
    -- impersonate the player because its matching id is always 0.
    local attackerId = validUserId(info.attackerUserId) and info.attackerUserId or nil
    local targetId = validUserId(info.targetUserId) and info.targetUserId or nil
    if info.attackerIsBot ~= true and attackerId == localUserId then
        return "KILL"
    end
    if info.targetIsBot ~= true and targetId == localUserId then
        return "DEATH"
    end
    return "NEUTRAL"
end

function KillFeedPolicy.accent(role)
    return ROLE_ACCENT[role] or ROLE_ACCENT.NEUTRAL
end

function KillFeedPolicy.describe(info, localUserId)
    if type(info) ~= "table" then return nil end
    local attacker = cleanName(info.attacker)
    local target = cleanName(info.target)
    -- Both sides are mandatory: an anonymous row would read as a bug.
    if not attacker or not target then return nil end
    local role = KillFeedPolicy.role(info, localUserId)
    return {
        attacker = attacker,
        target = target,
        weapon = KillFeedPolicy.weaponLabel(info.weapon),
        headshot = info.headshot == true,
        role = role,
        accent = KillFeedPolicy.accent(role),
    }
end

function KillFeedPolicy.background(role)
    if role == "KILL" then return { 45, 55, 47 } end
    if role == "DEATH" then return { 56, 43, 43 } end
    return { 43, 48, 47 }
end

return KillFeedPolicy
