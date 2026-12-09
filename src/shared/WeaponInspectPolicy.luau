-- IRON YARD / pure first-person weapon inspect envelope.
-- Cosmetic only: no recoil, accuracy, ammunition or server rule is touched.
local WeaponInspectPolicy = {}

WeaponInspectPolicy.DURATION = 1.15

local function smooth(value)
    value = math.clamp(value, 0, 1)
    return value * value * (3 - 2 * value)
end

-- Returns nil outside the animation. The pose is deliberately small: the
-- weapon rolls toward the camera without ever covering the crosshair.
function WeaponInspectPolicy.sample(elapsed)
    if type(elapsed) ~= "number" or elapsed ~= elapsed or elapsed < 0 then return nil end
    if elapsed > WeaponInspectPolicy.DURATION then return nil end
    local t = elapsed / WeaponInspectPolicy.DURATION
    local rise = smooth(t / 0.18)
    local fall = 1 - smooth((t - 0.82) / 0.18)
    local alpha = math.min(rise, fall)
    -- A single eased sweep in and out of the showcase angle.
    local turn = math.sin(math.pi * math.clamp((t - 0.12) / 0.76, 0, 1))
    return {
        alpha = alpha,
        turn = turn,
        x = 0.015 * alpha,
        y = 0.020 * alpha,
        z = 0.025 * alpha,
        yaw = 24 * turn,
        pitch = -9 * alpha,
        roll = 32 * turn,
    }
end

-- Only a live, idle first-person weapon can be inspected. Menu, reload,
-- scope and sprint keep their established pose authority.
function WeaponInspectPolicy.canStart(state)
    if type(state) ~= "table" then return false end
    if type(state.weaponId) ~= "string" or state.weaponId == "" then return false end
    if state.reloading == true or state.scoped == true then return false end
    if state.sprinting == true or state.menuOpen == true then return false end
    if state.alive == false then return false end
    return true
end

-- Any authoritative action ends the flourish immediately.
function WeaponInspectPolicy.cancels(event)
    return event == "FIRE" or event == "RELOAD" or event == "AIM"
        or event == "SWAP" or event == "SPRINT" or event == "DEATH"
end

return WeaponInspectPolicy
