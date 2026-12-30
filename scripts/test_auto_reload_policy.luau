-- Auto-reload policy: one bounded request after a confirmed empty magazine.
local Policy = require("../src/shared/AutoReloadPolicy")

local function ok(value, description)
    assert(value == true, description)
end
local function no(value, description)
    assert(value == false, description)
end

local state = Policy.new()
ok(Policy.shouldReload(state, 10, "AssaultRifle", "AssaultRifle", 0, 30,
    false, true, true), "empty equipped magazine requests a reload")
no(Policy.shouldReload(state, 10.1, "AssaultRifle", "AssaultRifle", 0, 30,
    false, true, true), "same empty magazine is not retried immediately")
no(Policy.shouldReload(state, 10 + Policy.RETRY_SECONDS - 0.01, "AssaultRifle",
    "AssaultRifle", 0, 30, false, true, true), "retry waits for RETRY_SECONDS")
ok(Policy.shouldReload(state, 10 + Policy.RETRY_SECONDS, "AssaultRifle",
    "AssaultRifle", 0, 30, false, true, true), "retry accepted after delay")
ok(Policy.shouldReload(state, 10.8, "Pistol", "Pistol", 0, 14,
    false, true, true), "another weapon can request immediately")

-- Every guard is independent and keeps the previous retry record untouched.
local guarded = Policy.new()
ok(Policy.shouldReload(guarded, 1, "Pistol", "Pistol", 0, 14, false, true, true),
    "baseline request accepted")
local beforeWeapon, beforeAt = guarded.weaponId, guarded.requestedAt
no(Policy.shouldReload(guarded, 2, "Pistol", "Pistol", 0, 14, true, true, true),
    "active reload never re-requests")
no(Policy.shouldReload(guarded, 2, "Pistol", "Pistol", 1, 14, false, true, true),
    "non-empty magazine never requests")
no(Policy.shouldReload(guarded, 2, "Pistol", "Pistol", 0, 0, false, true, true),
    "unlimited or unknown weapon never requests")
no(Policy.shouldReload(guarded, 2, "Pistol", "Pistol", 0, -1, false, true, true),
    "invalid capacity never requests")
no(Policy.shouldReload(guarded, 2, "Pistol", "Shotgun", 0, 14, false, true, true),
    "non-current weapon never requests")
no(Policy.shouldReload(guarded, 2, "Pistol", "Pistol", 0, 14, false, false, true),
    "dead player never requests")
no(Policy.shouldReload(guarded, 2, "Pistol", "Pistol", 0, 14, false, true, false),
    "blocked input or inactive phase never requests")
assert(guarded.weaponId == beforeWeapon and guarded.requestedAt == beforeAt,
    "rejected snapshots do not consume the retry window")

-- Malformed inputs are rejected without touching state.
local weird = Policy.new()
no(Policy.shouldReload(nil, 1, "Pistol", "Pistol", 0, 14, false, true, true),
    "nil state rejected")
no(Policy.shouldReload(weird, 0 / 0, "Pistol", "Pistol", 0, 14, false, true, true),
    "NaN clock rejected")
no(Policy.shouldReload(weird, math.huge, "Pistol", "Pistol", 0, 14, false, true, true),
    "infinite clock rejected")
no(Policy.shouldReload(weird, -1, "Pistol", "Pistol", 0, 14, false, true, true),
    "negative clock rejected")
no(Policy.shouldReload(weird, 1, "", "", 0, 14, false, true, true),
    "empty weapon rejected")
no(Policy.shouldReload(weird, 1, "Pistol", "Pistol", 0 / 0, 14, false, true, true),
    "NaN ammo rejected")
assert(weird.weaponId == nil, "invalid inputs leave state untouched")
assert(Policy.reset(weird) == true and Policy.reset(nil) == false,
    "reset is safe")
assert(Policy.reset(guarded) == true and guarded.weaponId == nil,
    "reset clears retry memory")

-- Stress: empty snapshots from repeated trigger attempts stay bounded.
local stress = Policy.new()
local accepted = 0
for index = 1, 1000 do
    local now = index * 0.05
    if Policy.shouldReload(stress, now, "AssaultRifle", "AssaultRifle", 0, 30,
        false, true, true) then
        accepted += 1
    end
end
local expected = math.floor((999 * 0.05) / Policy.RETRY_SECONDS) + 1
assert(accepted > 0 and accepted <= expected + 1,
    "repeated empty snapshots must not flood reload requests")
assert(stress.weaponId == "AssaultRifle", "stress tracks the last weapon")

print("IRON YARD auto-reload policy: OK")
