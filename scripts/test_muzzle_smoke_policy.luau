-- Muzzle smoke policy: desktop-only budget and bounded plume geometry.
local Policy = require("../src/shared/MuzzleSmokePolicy")

local function ok(value, description)
    assert(value == true, description)
end
local function no(value, description)
    assert(value == false, description)
end

assert(Policy.BALANCED_INTERVAL == 0.32, "balanced cadence")
assert(Policy.QUALITY_INTERVAL == 0.20, "quality cadence")
assert(Policy.interval("ECO", false, "AssaultRifle") == math.huge,
    "ECO never emits smoke")
assert(Policy.interval("BALANCED", true, "AssaultRifle") == math.huge,
    "touch devices never emit smoke")
assert(Policy.interval("QUALITY", true, "AssaultRifle") == math.huge,
    "touch quality never emits smoke")
assert(Policy.interval("BALANCED", false, "Knife") == math.huge,
    "knife has no muzzle smoke")
assert(Policy.interval("BALANCED", false, "AssaultRifle") == Policy.BALANCED_INTERVAL,
    "desktop balanced cadence")
assert(Policy.interval("QUALITY", false, "Shotgun") == Policy.QUALITY_INTERVAL,
    "desktop quality cadence")

local state = Policy.new()
ok(Policy.shouldEmit(state, 10, "BALANCED", false, "AssaultRifle"),
    "first desktop shot emits a wisp")
no(Policy.shouldEmit(state, 10.1, "BALANCED", false, "AssaultRifle"),
    "cadence blocks the next shot")
no(Policy.shouldEmit(state, 10 + Policy.BALANCED_INTERVAL - 0.01,
    "BALANCED", false, "AssaultRifle"), "cadence boundary stays closed")
ok(Policy.shouldEmit(state, 10 + Policy.BALANCED_INTERVAL,
    "BALANCED", false, "AssaultRifle"), "cadence boundary opens")
ok(Policy.shouldEmit(state, 10.6, "QUALITY", false, "Pistol"),
    "quality interval is shorter")
no(Policy.shouldEmit(state, 10.7, "ECO", false, "Pistol"),
    "ECO never emits")
no(Policy.shouldEmit(state, 11, "QUALITY", true, "Pistol"),
    "touch never emits")

-- Malformed or backwards clocks and unknown weapons are refused.
no(Policy.shouldEmit(nil, 1, "QUALITY", false, "Pistol"), "nil state rejected")
no(Policy.shouldEmit(state, 0 / 0, "QUALITY", false, "Pistol"), "NaN clock rejected")
no(Policy.shouldEmit(state, math.huge, "QUALITY", false, "Pistol"), "infinite clock rejected")
no(Policy.shouldEmit(state, -1, "QUALITY", false, "Pistol"), "negative clock rejected")
no(Policy.shouldEmit(state, 1, "QUALITY", false, "UnknownGun"), "unknown weapon rejected")

-- Backwards clock never emits or resets the accumulated schedule.
local monotonic = Policy.new()
ok(Policy.shouldEmit(monotonic, 20, "QUALITY", false, "AssaultRifle"), "seed time")
local before = monotonic.lastAt
no(Policy.shouldEmit(monotonic, 19, "QUALITY", false, "AssaultRifle"),
    "backwards clock rejected")
assert(monotonic.lastAt == before, "backwards clock keeps last emission time")
assert(Policy.reset(monotonic) == true and monotonic.lastAt == nil
    and monotonic.emitted == 0, "reset clears state")
assert(Policy.reset(nil) == false, "nil reset rejected")

-- Automatic burst: emissions stay proportional to elapsed time, not shots.
local burst = Policy.new()
local emitted = 0
for shot = 1, 1000 do
    local now = shot * 0.082
    if Policy.shouldEmit(burst, now, "BALANCED", false, "VectorSMG") then
        emitted += 1
    end
end
local total = 1000 * 0.082
assert(emitted > 0 and emitted <= math.floor(total / Policy.BALANCED_INTERVAL) + 1,
    "smoke cadence stays bounded during an automatic burst")
assert(burst.emitted == emitted, "emission counter matches accepted wisps")

-- Plume specs stay small, short-lived and complete for every weapon.
for _, weapon in ipairs({ "AssaultRifle", "VectorSMG", "Pistol", "Shotgun",
    "Sniper", "Marksman", "Revolver", "Knife", "Unknown" }) do
    local spec = Policy.spec(weapon)
    assert(spec.startSize > 0 and spec.endSize > spec.startSize,
        "plume grows from a small source: " .. weapon)
    assert(spec.endSize <= 0.5, "plume size stays bounded: " .. weapon)
    assert(spec.length > 0 and spec.length <= 0.8, "plume length bounded: " .. weapon)
    assert(spec.rise >= 0 and spec.rise <= 0.4, "plume rise bounded: " .. weapon)
    assert(spec.duration > 0 and spec.duration <= Policy.MAX_DURATION,
        "plume duration fits the transient pool: " .. weapon)
    assert(spec.alpha >= 0.7 and spec.alpha < 1, "plume starts translucent: " .. weapon)
end

print("IRON YARD muzzle smoke policy: OK")
