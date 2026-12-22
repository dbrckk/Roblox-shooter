-- IRON YARD / elimination camera policy regression (pure Luau).
local Policy = require("../src/shared/KillcamPolicy")

local victim = { x = 10, y = 5, z = 20 }
local attacker = { x = 30, y = 5, z = 20 }

assert(Policy.DURATION > 0.8 and Policy.DURATION < 3)
assert(Policy.point({ x = 1, y = 2, z = 3 }).y == 2)
assert(Policy.point({ 1, 2, 3 }).z == 3)
assert(Policy.point(nil) == nil)
assert(Policy.point({ x = 0 / 0, y = 1, z = 1 }) == nil)
assert(Policy.point({ x = 1 / 0, y = 1, z = 1 }) == nil)
assert(Policy.point({ x = 1e9, y = 1e9, z = 1e9 }) == nil, "Huge points are rejected")
assert(Policy.distance(victim, attacker) == 20)
assert(Policy.distance(nil, attacker) == nil)

assert(Policy.shouldPlay({
    dead = true, phase = "LIVE", victim = victim, attacker = attacker,
}), "A valid live death may play the camera")
assert(not Policy.shouldPlay({ dead = false, live = true, victim = victim, attacker = attacker }),
    "Only a real death starts it")
assert(not Policy.shouldPlay({
    dead = true, phase = "RESULTS", victim = victim, attacker = attacker,
}), "Results never start a killcam")
assert(not Policy.shouldPlay({
    dead = true, phase = "LIVE", spectating = true, victim = victim, attacker = attacker,
}), "Spectating owns the camera")
assert(not Policy.shouldPlay({
    dead = true, phase = "LIVE", practice = true, victim = victim, attacker = attacker,
}), "Practice deaths never play it")
assert(not Policy.shouldPlay({
    dead = true, phase = "LIVE", victim = victim, attacker = victim,
}), "A zero-distance attacker is rejected")
assert(not Policy.shouldPlay({
    dead = true, phase = "LIVE", victim = victim,
    attacker = { x = 1e4, y = 1e4, z = 1e4 },
}), "A teleported attacker snapshot is rejected")

local shot = Policy.shot(victim, attacker)
assert(shot, "A normal pair produces a shot")
assert(shot.position.y > victim.y, "The camera rises for a readable frame")
assert(math.abs(shot.position.x - 6) < 0.001, "The camera pulls back along the shot axis")
assert(math.abs(shot.position.z - 20) < 0.001)
assert(math.abs(shot.look.x - 30) < 0.001 and shot.look.y > attacker.y)
assert(math.abs(shot.distance - 20) < 0.001)
assert(Policy.shot(victim, victim) == nil, "Identical points have no valid shot")

local above = Policy.shot(victim, { x = 10, y = 40, z = 20 })
assert(above and above.position, "A vertical attacker still gets a safe fallback")
assert(math.abs(above.position.z - (victim.z + 4)) < 0.001)

assert(Policy.blend(0, false) == 0)
assert(Policy.blend(1, false) == 1)
local mid = Policy.blend(Policy.APPROACH * 0.5, false)
assert(mid > 0 and mid < 1, "The approach is a smooth partial blend")
assert(Policy.blend(0.2, true) == 1, "Reduced motion snaps to the final frame")
assert(Policy.blend(0 / 0, false) == 0)
assert(Policy.blend(2, false) == 1)

assert(Instance == nil and game == nil, "KillcamPolicy must stay pure")
print("IRON YARD killcam policy: validation, framing, blend and reduced motion OK")
