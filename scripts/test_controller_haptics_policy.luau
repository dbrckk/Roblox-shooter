-- IRON YARD / pure gamepad haptics policy regression.
local Policy = require("../src/shared/ControllerHapticsPolicy")

local events = Policy.list()
assert(#events == 7, "seven haptic events")
local seen = {}
for _, name in ipairs(events) do
    assert(type(name) == "string" and not seen[name], "unique event name")
    seen[name] = true
    local spec = Policy.spec(name)
    assert(spec, "spec " .. name)
    assert(spec.motor == "Small" or spec.motor == "Large", name .. " motor")
    assert(spec.amplitude > 0 and spec.amplitude <= Policy.MAX_AMPLITUDE, name .. " amplitude")
    assert(spec.amplitude >= Policy.MIN_AMPLITUDE, name .. " amplitude floor")
    assert(spec.duration >= Policy.MIN_DURATION and spec.duration <= Policy.MAX_DURATION,
        name .. " duration")
    assert(spec.cooldown > 0 and spec.cooldown <= 0.5, name .. " cooldown")
end
assert(seen.Fire and seen.FireHeavy and seen.Hit and seen.Headshot and seen.Kill
    and seen.Damaged and seen.Reload)
assert(Policy.spec("Unknown") == nil and Policy.spec(nil) == nil and Policy.spec(7) == nil)

-- Shot weight selects a motor only: never a gameplay value.
assert(Policy.fireEvent("Shotgun") == "FireHeavy")
assert(Policy.fireEvent("Sniper") == "FireHeavy")
assert(Policy.fireEvent("AssaultRifle") == "Fire")
assert(Policy.fireEvent("Pistol") == "Fire")
assert(Policy.fireEvent("VectorSMG") == "Fire")
assert(Policy.fireEvent("Knife") == nil, "a thrown knife never rumbles")
assert(Policy.fireEvent(nil) == nil and Policy.fireEvent(12) == nil)

-- Only the authoritative hit verdict picks the cue.
assert(Policy.hitEvent(false, false) == "Hit")
assert(Policy.hitEvent(true, false) == "Headshot")
assert(Policy.hitEvent(false, true) == "Kill")
assert(Policy.hitEvent(true, true) == "Kill", "a kill outranks a headshot")
assert(Policy.hitEvent(nil, nil) == "Hit")
assert(Policy.hitEvent("yes", "yes") == "Hit", "only strict booleans upgrade the cue")

-- Accessibility and device guards.
local ready = { reducedMotion = false, menuOpen = false, gamepad = true, supported = true }
assert(Policy.enabled(ready) == true)
assert(Policy.enabled({ reducedMotion = true, menuOpen = false, gamepad = true, supported = true }) == false,
    "reduced motion silences haptics")
assert(Policy.enabled({ reducedMotion = false, menuOpen = true, gamepad = true, supported = true }) == false,
    "the Roblox menu silences haptics")
assert(Policy.enabled({ reducedMotion = false, menuOpen = false, gamepad = false, supported = true }) == false,
    "keyboard and touch players get no rumble")
assert(Policy.enabled({ reducedMotion = false, menuOpen = false, gamepad = true, supported = false }) == false,
    "an unsupported motor is never driven")
assert(Policy.enabled(nil) == false and Policy.enabled({}) == false)

-- Bounds and cooldown.
for _, name in ipairs(events) do
    local spec = Policy.spec(name)
    local pulse = Policy.pulse(name, 100, nil, ready)
    assert(pulse, "pulse " .. name)
    assert(pulse.motor == spec.motor)
    assert(pulse.amplitude >= Policy.MIN_AMPLITUDE and pulse.amplitude <= Policy.MAX_AMPLITUDE)
    assert(pulse.duration >= Policy.MIN_DURATION and pulse.duration <= Policy.MAX_DURATION)
    assert(Policy.pulse(name, 100 + spec.cooldown - 0.001, 100, ready) == nil,
        name .. " respects its cooldown")
    assert(Policy.pulse(name, 100 + spec.cooldown + 1e-9, 100, ready) ~= nil,
        name .. " returns after its cooldown")
    assert(Policy.pulse(name, 50, 100, ready) ~= nil, name .. " recovers after a clock rewind")
    assert(Policy.pulse(name, 0 / 0, nil, ready) == nil, name .. " rejects NaN clock")
    assert(Policy.pulse(name, math.huge, nil, ready) == nil, name .. " rejects infinite clock")
    assert(Policy.pulse(name, 100, nil, { reducedMotion = true, gamepad = true, supported = true }) == nil)
end
assert(Policy.pulse("Unknown", 1, nil, ready) == nil)

-- Each pulse is a fresh table: a caller cannot corrupt the shared spec.
local first = Policy.pulse("Kill", 10, nil, ready)
local second = Policy.pulse("Kill", 50, nil, ready)
assert(first ~= second)
first.amplitude = 99
assert(Policy.pulse("Kill", 90, nil, ready).amplitude <= Policy.MAX_AMPLITUDE)

-- A held trigger at 10 Hz never produces more than one pulse per cooldown.
local fired, lastAt = 0, nil
for tick = 1, 30 do
    local now = tick / 10
    if Policy.pulse("Fire", now, lastAt, ready) then
        fired += 1
        assert(lastAt == nil or now - lastAt >= Policy.spec("Fire").cooldown - 1e-9)
        lastAt = now
    end
end
assert(fired >= 1 and fired <= 30)
-- A burst of identical-timestamp calls only pulses once.
local burst = 0
for _ = 1, 100 do
    if Policy.pulse("Hit", 5, 5 - 0.001, ready) == nil then burst += 1 end
end
assert(burst == 100, "a saturated cooldown never double pulses")

print("IRON YARD controller haptics policy: OK")
