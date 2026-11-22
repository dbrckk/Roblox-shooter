-- IRON YARD / cadence-aware input polling for held automatic fire.
-- The server still owns each accepted shot. This only schedules client
-- attempts at the same pace as the local prediction gate.
local Policy = {}
Policy.IDLE_POLL_SECONDS = 0.10
Policy.MIN_AUTOMATIC_WAIT_SECONDS = 0.04
-- Local fireWeapon already requires 101.5% of cooldown; a small margin
-- avoids a too-early timer waking and skipping the desired next shot.
Policy.COOLDOWN_MARGIN = 1.035

local function finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

function Policy.isAutomatic(weapon)
    return type(weapon) == "table" and weapon.automatic == true
        and type(weapon.fireCooldown) == "number"
        and weapon.fireCooldown == weapon.fireCooldown
        and weapon.fireCooldown > 0
        and weapon.fireCooldown < math.huge
end

function Policy.waitSeconds(weapon, now, lastShotAt, globalReadyAt)
    if not Policy.isAutomatic(weapon) then return Policy.IDLE_POLL_SECONDS end
    local interval = math.max(Policy.MIN_AUTOMATIC_WAIT_SECONDS,
        weapon.fireCooldown * Policy.COOLDOWN_MARGIN)
    if not finite(now) then return interval end
    local nextShotAt = finite(lastShotAt) and lastShotAt + interval or now
    if finite(globalReadyAt) then nextShotAt = math.max(nextShotAt, globalReadyAt) end
    return nextShotAt > now and math.min(interval, nextShotAt - now) or interval
end

return Policy
