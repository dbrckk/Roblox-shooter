-- IRON YARD / cosmetic inspect envelope regression (pure Luau).
local Policy = require("../src/shared/WeaponInspectPolicy")

assert(Policy.DURATION > 0.6 and Policy.DURATION < 2, "Inspect stays a short flourish")

assert(Policy.sample(-1) == nil, "Negative time rejected")
assert(Policy.sample(0 / 0) == nil, "NaN rejected")
assert(Policy.sample(math.huge) == nil, "Infinity rejected")
assert(Policy.sample(Policy.DURATION + 0.01) == nil, "Past the duration rejected")
assert(Policy.sample("0.2") == nil, "Non-number rejected")

local start = Policy.sample(0)
assert(start and start.alpha == 0, "Animation starts at rest")
local mid = Policy.sample(Policy.DURATION * 0.5)
assert(mid and mid.alpha > 0.95, "Midpoint holds the showcase angle")
local endPose = Policy.sample(Policy.DURATION)
assert(endPose and endPose.alpha == 0, "Animation returns to rest")
assert(math.abs(mid.yaw) > 1 and math.abs(mid.roll) > 1,
    "Midpoint rotates the weapon visibly")
assert(math.abs(mid.pitch) <= 12, "Pitch stays subtle")
assert(math.abs(mid.x) + math.abs(mid.y) + math.abs(mid.z) < 0.1,
    "Translation never yanks the viewmodel off-screen")

local lastAlpha = -1
for step = 0, 45 do
    local pose = Policy.sample(step / 45 * Policy.DURATION)
    assert(pose, "Whole timeline is sampleable")
    assert(pose.alpha >= 0 and pose.alpha <= 1, "Alpha is normalised")
    if step <= 10 then
        assert(pose.alpha >= lastAlpha - 1e-9, "Rise phase is monotonic")
        lastAlpha = pose.alpha
    end
end

assert(Policy.canStart({ weaponId = "AssaultRifle" }), "Idle weapon can be inspected")
assert(not Policy.canStart(), "Missing state rejected")
assert(not Policy.canStart({}), "Missing weapon rejected")
assert(not Policy.canStart({ weaponId = "" }), "Empty weapon rejected")
assert(not Policy.canStart({ weaponId = "Pistol", reloading = true }), "Reload blocks inspect")
assert(not Policy.canStart({ weaponId = "Pistol", scoped = true }), "ADS blocks inspect")
assert(not Policy.canStart({ weaponId = "Pistol", sprinting = true }), "Sprint blocks inspect")
assert(not Policy.canStart({ weaponId = "Pistol", menuOpen = true }), "Menu blocks inspect")
assert(not Policy.canStart({ weaponId = "Pistol", alive = false }), "Dead player cannot inspect")

for _, event in ipairs({ "FIRE", "RELOAD", "AIM", "SWAP", "SPRINT", "DEATH" }) do
    assert(Policy.cancels(event), "Event must cancel inspect: " .. event)
end
for _, event in ipairs({ "MOVE", "", nil, "IDLE" }) do
    assert(not Policy.cancels(event), "Unrelated event must not cancel inspect")
end

assert(Instance == nil and game == nil, "WeaponInspectPolicy must stay pure")
print("IRON YARD weapon inspect: bounded envelope, idle-only start and cancellation OK")
