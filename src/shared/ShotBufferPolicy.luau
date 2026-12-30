-- IRON YARD / single-slot input buffer for semi-automatic weapons.
-- Purely client-side intent pacing: the server still validates cadence,
-- ammunition, line of sight and damage for every accepted shot.
local Policy = {}

Policy.WINDOW = 0.18
Policy.GRACE = 0.08

local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

local function clear(state)
    state.token = nil
    state.weaponId = nil
    state.readyAt = nil
    state.expiresAt = nil
end

function Policy.new()
    return { serial = 0, token = nil, weaponId = nil,
        readyAt = nil, expiresAt = nil }
end

-- A single press during the remaining local cooldown may be remembered once.
-- Automatic weapons keep their held-fire loop and never enter this buffer.
-- Repeated presses on the same pending weapon do not extend its deadline.
function Policy.arm(state, weaponId, weapon, now, readyAt)
    if type(state) ~= "table" or type(weaponId) ~= "string" or weaponId == ""
        or type(weapon) ~= "table" or not finite(now) or not finite(readyAt) then
        return false
    end
    if weapon.automatic == true then return false end
    local cooldown = weapon.fireCooldown
    if not finite(cooldown) or cooldown <= 0 then return false end
    if readyAt <= now or readyAt - now > Policy.WINDOW then return false end
    if state.token ~= nil and state.weaponId == weaponId then return false end
    state.serial = (state.serial or 0) + 1
    state.token = state.serial
    state.weaponId = weaponId
    state.readyAt = readyAt
    state.expiresAt = readyAt + Policy.GRACE
    return true, state.token
end

-- Consume the buffered press exactly once when its effective time is reached.
-- An expired, early or foreign token leaves any newer pending press intact.
function Policy.claim(state, weaponId, token, now)
    if type(state) ~= "table" or type(weaponId) ~= "string"
        or not finite(token) or not finite(now) then
        return false
    end
    if state.token ~= token or state.weaponId ~= weaponId then
        return false
    end
    local readyAt = state.readyAt
    local expiresAt = state.expiresAt
    clear(state)
    return finite(readyAt) and finite(expiresAt)
        and now >= readyAt and now <= expiresAt
end

-- Any authoritative interruption (swap, reload, menu, focus loss, death)
-- drops the pending intent immediately.
function Policy.cancel(state)
    if type(state) ~= "table" then return false end
    local wasActive = state.token ~= nil
    clear(state)
    return wasActive
end

return Policy
