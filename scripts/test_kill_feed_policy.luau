-- IRON YARD / kill-feed presentation regression.
-- Pure Luau: no Roblox services, no server mutation.
local Policy = require("../src/shared/KillFeedPolicy")

local function row(overrides)
    local info = {
        attacker = "Warden", target = "Rook", weapon = "AssaultRifle",
        headshot = false, attackerUserId = 101, targetUserId = 202,
    }
    for key, value in pairs(overrides or {}) do info[key] = value end
    return info
end

local normal = Policy.describe(row(), 303)
assert(normal, "A valid row must be kept")
assert(normal.attacker == "Warden" and normal.target == "Rook")
assert(normal.weapon == "AR-24", "Known weapons use compact names")
assert(normal.role == "NEUTRAL" and not normal.headshot)

local labels = {
    AssaultRifle = "AR-24", Pistol = "PISTOL", Shotgun = "B-8",
    Sniper = "SNIPER", Knife = "KNIFE", VX = "VX",
}
for weaponId, label in pairs(labels) do
    assert(Policy.weaponLabel(weaponId) == label, "Unexpected label for " .. weaponId)
end
for _, invalid in ipairs({ nil, "", "Unknown", 42, true, {} }) do
    assert(Policy.weaponLabel(invalid) == "WEAPON",
        "Unknown weapon must use the neutral tag")
end

local function without(field)
    local info = row()
    info[field] = nil
    return info
end

assert(not Policy.describe(nil), "Missing row rejected")
assert(not Policy.describe("Warden"), "String row rejected")
assert(not Policy.describe(without("attacker")), "Missing attacker rejected")
assert(not Policy.describe(without("target")), "Missing target rejected")
assert(not Policy.describe(row({ attacker = "   " })), "Blank attacker rejected")
assert(not Policy.describe(row({ target = "\n\t" })), "Control-only target rejected")
assert(not Policy.describe(row({ attacker = 7, target = "Rook" })), "Non-string name rejected")

local long = Policy.describe(row({ attacker = string.rep("A", 60) }), 0)
assert(#long.attacker == Policy.MAX_NAME, "Long names are bounded")
local spaced = Policy.describe(row({ target = "  Two\n\t Lines  " }), 0)
assert(spaced.target == "Two Lines", "Whitespace and controls are collapsed")

local headshot = Policy.describe(row({ headshot = true }), 0)
assert(headshot.headshot, "Confirmed headshot flag preserved")
assert(not Policy.describe(row({ headshot = "yes" }), 0).headshot,
    "Truthy non-booleans must not fake a headshot")

-- Own kill/death highlighting only trusts a valid non-bot user id.
assert(Policy.role(row({ attackerUserId = 101 }), 101) == "KILL")
assert(Policy.role(row({ targetUserId = 202 }), 202) == "DEATH")
assert(Policy.role(row({ attackerUserId = 101 }), 999) == "NEUTRAL")
assert(Policy.role(row({ attackerUserId = 101, attackerIsBot = true }), 101) == "NEUTRAL",
    "A bot can never own the local kill row")
assert(Policy.role(row({ targetUserId = 202, targetIsBot = true }), 202) == "NEUTRAL",
    "A bot target can never own the local death row")
-- The human side keeps its accent even when the other side is a bot.
assert(Policy.role(row({ attackerUserId = 101, targetIsBot = true, targetUserId = 0 }), 101) == "KILL",
    "Killing a bot is still a local kill")
assert(Policy.role(row({ attackerIsBot = true, attackerUserId = 0, targetUserId = 202 }), 202) == "DEATH",
    "Dying to a bot is still a local death")
for _, invalidId in ipairs({ 0, 1.5, math.huge, -math.huge, 0 / 0, "101" }) do
    local info = row()
    info.attackerUserId = invalidId
    assert(Policy.role(info, 101) == "NEUTRAL", "Invalid attacker id must not match")
end
local noAttackerId = row()
noAttackerId.attackerUserId = nil
assert(Policy.role(noAttackerId, 101) == "NEUTRAL", "Missing attacker id must not match")
for _, invalidLocal in ipairs({ 0, nil, 1.5, math.huge, 0 / 0, "101" }) do
    assert(Policy.role(row({ attackerUserId = 101 }), invalidLocal) == "NEUTRAL",
        "Invalid local id must not match")
end

local kill = Policy.describe(row({ attackerUserId = 101 }), 101)
local death = Policy.describe(row({ targetUserId = 202 }), 202)
assert(kill.role == "KILL" and death.role == "DEATH")
assert(kill.accent[2] > kill.accent[1] and kill.accent[2] > kill.accent[3],
    "Own kills use the green accent")
assert(death.accent[1] > death.accent[2] and death.accent[1] > death.accent[3],
    "Own deaths use the red accent")
assert(Policy.accent("UNKNOWN")[1] == 185, "Unknown roles fall back to neutral")
for _, role in ipairs({ "KILL", "DEATH", "NEUTRAL" }) do
    local bg = Policy.background(role)
    assert(type(bg) == "table" and #bg == 3, "Row background is a colour triplet")
end

-- The module is pure: no Roblox global may be required to evaluate it.
assert(Instance == nil and game == nil, "KillFeedPolicy must stay pure")

print("IRON YARD validated kill feed: weapon tags, own kill/death and hostile data: OK")
