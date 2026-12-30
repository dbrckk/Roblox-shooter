-- IRON YARD / pure gamepad haptic feedback policy.
-- Client-only feedback: no gameplay authority, no score, no network.
-- Every pulse is bounded and rate-limited per event so an automatic burst
-- or a corrupted caller can never hold a motor on.
local Policy = {}

Policy.MAX_AMPLITUDE = 0.75
Policy.MIN_AMPLITUDE = 0.05
Policy.MIN_DURATION = 0.03
Policy.MAX_DURATION = 0.18

-- Only server-confirmed events reach the strong motor: a predicted shot or a
-- local miss never celebrates. `Hit`, `Headshot` and `Kill` come from the
-- authoritative WeaponFeedback remote.
local EVENTS = {
    Fire = { motor = "Small", amplitude = 0.24, duration = 0.05, cooldown = 0.06 },
    FireHeavy = { motor = "Large", amplitude = 0.38, duration = 0.075, cooldown = 0.10 },
    Hit = { motor = "Small", amplitude = 0.42, duration = 0.075, cooldown = 0.045 },
    Headshot = { motor = "Small", amplitude = 0.58, duration = 0.10, cooldown = 0.045 },
    Kill = { motor = "Large", amplitude = 0.62, duration = 0.14, cooldown = 0.10 },
    Damaged = { motor = "Large", amplitude = 0.55, duration = 0.16, cooldown = 0.28 },
    Reload = { motor = "Small", amplitude = 0.18, duration = 0.05, cooldown = 0.45 },
}

local EVENT_ORDER = { "Fire", "FireHeavy", "Hit", "Headshot", "Kill", "Damaged", "Reload" }

local HEAVY_WEAPONS = { Shotgun = true, Sniper = true }

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- Ordered event names, for diagnostics and the pure regression suite.
function Policy.list()
    return EVENT_ORDER
end

function Policy.spec(name)
    if type(name) ~= "string" then return nil end
    return EVENTS[name] or nil
end

-- Shot weight never reaches the client score: it only selects a motor.
function Policy.fireEvent(weaponId)
    if type(weaponId) ~= "string" or weaponId == "Knife" then return nil end
    if HEAVY_WEAPONS[weaponId] then return "FireHeavy" end
    return "Fire"
end

-- Only the server-confirmed hit verdict decides the cue; a kill outranks a
-- headshot, which outranks a body hit.
function Policy.hitEvent(headshot, killed)
    if killed == true then return "Kill" end
    if headshot == true then return "Headshot" end
    return "Hit"
end

-- Reduction of motion and the Roblox/system menu both silence haptics.
-- A gamepad must be the active input device and its motor supported.
function Policy.enabled(options)
    if type(options) ~= "table" then return false end
    if options.reducedMotion == true then return false end
    if options.menuOpen == true then return false end
    return options.gamepad == true and options.supported == true
end

-- Returns a fresh bounded pulse { motor, amplitude, duration } or nil when
-- the event is unknown, disabled, cooling down or has an invalid clock.
function Policy.pulse(name, now, lastAt, options)
    local spec = Policy.spec(name)
    if not spec or not finite(now) then return nil end
    if not Policy.enabled(options) then return nil end
    if finite(lastAt) and now >= lastAt and now - lastAt < spec.cooldown then
        return nil
    end
    return {
        motor = spec.motor,
        amplitude = math.clamp(spec.amplitude, Policy.MIN_AMPLITUDE, Policy.MAX_AMPLITUDE),
        duration = math.clamp(spec.duration, Policy.MIN_DURATION, Policy.MAX_DURATION),
    }
end

return Policy
