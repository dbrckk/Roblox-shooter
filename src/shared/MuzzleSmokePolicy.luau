-- IRON YARD / budgeted local muzzle smoke wisps after accepted player shots.
-- Pure policy: only a cosmetic hint for the shooter's own viewmodel. Desktop
-- presets above ECO emit a bounded cadence into the existing transient pool;
-- touch devices and ECO never allocate a wisp.
local Policy = {}

Policy.BALANCED_INTERVAL = 0.32
Policy.QUALITY_INTERVAL = 0.20
Policy.MAX_DURATION = 0.5

local PLUMES = {
    Shotgun = { startSize = 0.10, endSize = 0.42, length = 0.50, rise = 0.24,
        duration = 0.38, alpha = 0.84 },
    Sniper = { startSize = 0.09, endSize = 0.40, length = 0.62, rise = 0.22,
        duration = 0.38, alpha = 0.82 },
    Revolver = { startSize = 0.08, endSize = 0.30, length = 0.40, rise = 0.18,
        duration = 0.34, alpha = 0.80 },
    Marksman = { startSize = 0.08, endSize = 0.34, length = 0.48, rise = 0.20,
        duration = 0.36, alpha = 0.80 },
    AssaultRifle = { startSize = 0.07, endSize = 0.32, length = 0.42, rise = 0.19,
        duration = 0.34, alpha = 0.78 },
    VectorSMG = { startSize = 0.06, endSize = 0.26, length = 0.34, rise = 0.16,
        duration = 0.30, alpha = 0.78 },
    Pistol = { startSize = 0.06, endSize = 0.27, length = 0.36, rise = 0.17,
        duration = 0.32, alpha = 0.78 },
}

local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

function Policy.new()
    return { lastAt = nil, emitted = 0 }
end

function Policy.reset(state)
    if type(state) ~= "table" then return false end
    state.lastAt = nil
    state.emitted = 0
    return true
end

function Policy.interval(preset, touch, weaponId)
    if touch == true or preset == "ECO" or preset == nil then return math.huge end
    if type(weaponId) ~= "string" or not PLUMES[weaponId] then return math.huge end
    if preset == "QUALITY" then return Policy.QUALITY_INTERVAL end
    return Policy.BALANCED_INTERVAL
end

function Policy.shouldEmit(state, now, preset, touch, weaponId)
    if type(state) ~= "table" or not finite(now) or now < 0 then return false end
    local gap = Policy.interval(preset, touch, weaponId)
    if gap == math.huge then return false end
    local last = state.lastAt
    if last ~= nil and (not finite(last) or now < last or now - last < gap) then
        return false
    end
    state.lastAt = now
    state.emitted = (state.emitted or 0) + 1
    return true
end

function Policy.spec(weaponId)
    local plume = type(weaponId) == "string" and PLUMES[weaponId] or PLUMES.AssaultRifle
    return {
        startSize = plume.startSize,
        endSize = plume.endSize,
        length = plume.length,
        rise = plume.rise,
        duration = plume.duration,
        alpha = plume.alpha,
    }
end

return Policy
