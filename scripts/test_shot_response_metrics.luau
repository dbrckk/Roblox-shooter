local Metrics = require("../src/shared/ShotResponseMetrics")

local function close(actual, expected)
    assert(math.abs(actual - expected) < 0.000001)
end

assert(Metrics.start("AssaultRifle", 0) == nil and Metrics.snapshot() == nil)
Metrics.enable(true)
local rifle = Metrics.start("AssaultRifle", 1)
local pistol = Metrics.start("Pistol", 1.010)
assert(Metrics.present(1.025))
assert(not Metrics.present(1.030), "One frame cannot present the same shot twice")
assert(Metrics.hit(pistol, "Pistol", 1.070))
assert(not Metrics.hit(rifle, "Pistol", 1.075), "A different weapon cannot claim the sample")
assert(Metrics.hit(rifle, "AssaultRifle", 1.125), "Delayed hits match their own shot")
assert(not Metrics.hit(rifle, "AssaultRifle", 1.130), "Duplicate confirmation must be ignored")
local results = Metrics.snapshot()
assert(results.AssaultRifle.pose == nil, "An overwritten presentation contributes no sample")
close(results.Pistol.pose.p50, 15)
close(results.Pistol.hit.p95, 60)
close(results.AssaultRifle.hit.p50, 125)

local knife = Metrics.start("Knife", 2)
assert(not Metrics.present(2.750), "Background gaps are not pose latency")
assert(Metrics.hit(knife, "Knife", 3.8), "Valid projectile flight belongs in hit latency")
local expired = Metrics.start("Pistol", 4)
assert(not Metrics.hit(expired, "Pistol", 8))
local previousBout = Metrics.start("Sniper", 9)
Metrics.clearPending()
assert(not Metrics.hit(previousBout, "Sniper", 9.125))
assert(not Metrics.present(9.15))
assert(Metrics.snapshot().Pistol.hit.count == 1, "Completed measurements survive a round reset")

for i = 1, 66 do
    local at = 10 + i
    local id = Metrics.start("Shotgun", at)
    assert(Metrics.hit(id, "Shotgun", at + i / 1000))
end
local rolling = Metrics.snapshot().Shotgun.hit
assert(rolling.count == 48)
close(rolling.p50, 42)
close(rolling.p95, 64)

local previousActivation = Metrics.start("Pistol", 80)
Metrics.enable(false)
assert(not Metrics.hit(previousActivation, "Pistol", 80.100))
Metrics.enable(true)
assert(next(Metrics.snapshot()) == nil)
assert(Metrics.start("Pistol", 81) ~= previousActivation)
assert(not Metrics.hit(previousActivation, "Pistol", 81.050))
local swapped = Metrics.start("Sniper", 82)
Metrics.cancelPose()
assert(not Metrics.present(82.01))
assert(Metrics.hit(swapped, "Sniper", 82.1), "Changing weapons must not discard in-flight hit latency")
local overwritten = Metrics.start("AssaultRifle", 83)
for _ = 1, 64 do Metrics.start("AssaultRifle", 83) end
assert(not Metrics.hit(overwritten, "AssaultRifle", 83.05), "Pending measurements must have a fixed memory limit")
print("IRON YARD shot response: separate pose/hit timing, reset, expiry and bounded percentiles OK")
