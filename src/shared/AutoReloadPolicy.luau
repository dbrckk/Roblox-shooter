-- IRON YARD / automatic reload intent after a server-confirmed empty magazine.
-- Pure policy: the client only asks for the reload, the server still owns
-- ammunition, timing, cancellation and acceptance.
local Policy = {}

Policy.RETRY_SECONDS = 0.75

local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

function Policy.new()
    return { weaponId = nil, requestedAt = -math.huge }
end

function Policy.reset(state)
    if type(state) ~= "table" then return false end
    state.weaponId = nil
    state.requestedAt = -math.huge
    return true
end

-- Called for an authoritative Ammo snapshot. Only a live, allowed, equipped
-- weapon with an empty magazine and no active reload may request once; the
-- same weapon/state is not retried before RETRY_SECONDS.
function Policy.shouldReload(state, now, weaponId, currentWeaponId, loaded,
    capacity, reloading, alive, allowed)
    if type(state) ~= "table" or not finite(now) or now < 0 then return false end
    if type(weaponId) ~= "string" or weaponId == ""
        or type(currentWeaponId) ~= "string" or weaponId ~= currentWeaponId then
        return false
    end
    if not finite(loaded) or loaded ~= 0 then return false end
    if not finite(capacity) or capacity <= 0 then return false end
    if reloading ~= false then return false end
    if alive ~= true or allowed ~= true then return false end
    local last = state.requestedAt
    if state.weaponId == weaponId and finite(last) and now >= last
        and now - last < Policy.RETRY_SECONDS then
        return false
    end
    state.weaponId = weaponId
    state.requestedAt = now
    return true
end

return Policy
