-- IRON YARD / pure footstep, slide and landing dust budgets.
-- Cosmetic, client-local only: no gameplay read, no raycast, no server state.
-- Surface identity is shared with CombatVfxProfile so a material never shows
-- two different truths. Dust is emitted on loose surfaces only.
local Policy = {}

Policy.MAX_PUFFS = 8

-- Minimum delay between two emissions of the same kind, in seconds.
Policy.INTERVAL = {
    STEP = 0.26,
    LANDING = 0.18,
    SLIDE = 0.14,
}

Policy.SIZE_MIN = 0.30
Policy.SIZE_MAX = 1.60
Policy.OPACITY_MIN = 0.08
Policy.OPACITY_MAX = 0.30
Policy.LIFE_MIN = 0.30
Policy.LIFE_MAX = 0.90

-- Budget per graphics preset and touch device: 0 in ECO (no Part is even
-- created), 2..3 on mobile, 4..6 on desktop.
local BUDGET = {
    ["ECO|false"] = 0,
    ["ECO|true"] = 0,
    ["BALANCED|false"] = 4,
    ["BALANCED|true"] = 2,
    ["QUALITY|false"] = 6,
    ["QUALITY|true"] = 3,
}

-- Only loose, dusty surfaces lift a puff. Metal, polymer, glass, wood and
-- soft fabric stay clean; an unknown kind is never guessed.
local SURFACES = {
    STONE = { color = { 196, 190, 176 }, opacity = 0.20, size = 0.86, rise = 0.34, life = 0.52 },
    EARTH = { color = { 168, 146, 112 }, opacity = 0.22, size = 0.98, rise = 0.30, life = 0.58 },
}

-- Emission kinds and their strength envelopes.
local KINDS = {
    STEP = { size = { 0.55, 1.00 }, opacity = { 0.65, 1.00 }, life = { 1.00, 1.00 } },
    LANDING = { size = { 0.90, 1.50 }, opacity = { 1.00, 1.50 }, life = { 0.90, 1.30 } },
    SLIDE = { size = { 0.75, 0.95 }, opacity = { 0.85, 1.00 }, life = { 1.05, 1.20 } },
}

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function presetKey(preset, isTouch)
    local touch = isTouch == true
    if preset == "ECO" then return "ECO|" .. tostring(touch) end
    if preset == "QUALITY" then return "QUALITY|" .. tostring(touch) end
    return "BALANCED|" .. tostring(touch)
end

function Policy.budget(preset, isTouch)
    return BUDGET[presetKey(preset, isTouch)] or 0
end

function Policy.surface(kind)
    if type(kind) ~= "string" then return nil end
    return SURFACES[kind] or nil
end

function Policy.kind(name)
    if type(name) ~= "string" then return nil end
    return KINDS[name] or nil
end

-- A single emission is admitted only when the kind is known and its own
-- interval elapsed. A clock that went backwards (sleep/resume) recovers.
function Policy.shouldEmit(kind, now, lastAt)
    local spec = Policy.kind(kind)
    if not spec or not finite(now) then return false end
    if not finite(lastAt) then return true end
    local interval = Policy.INTERVAL[kind]
    if now < lastAt then return true end
    return now - lastAt >= interval
end

local function envelope(kind, strength)
    local spec = KINDS[kind]
    local value = finite(strength) and math.clamp(strength, 0, 1) or 0
    local function blend(range)
        return range[1] + (range[2] - range[1]) * value
    end
    return blend(spec.size), blend(spec.opacity), blend(spec.life)
end

-- Full puff description for one admitted contact. Bounded in size, opacity
-- and lifetime so a corrupt strength can never produce a giant opaque cloud.
function Policy.puff(kind, surfaceKind, strength)
    local kindSpec = Policy.kind(kind)
    local surface = Policy.surface(surfaceKind)
    if not kindSpec or not surface then return nil end
    local sizeScale, opacityScale, lifeScale = envelope(kind, strength)
    return {
        color = surface.color,
        size = math.clamp(surface.size * sizeScale, Policy.SIZE_MIN, Policy.SIZE_MAX),
        opacity = math.clamp(surface.opacity * opacityScale, Policy.OPACITY_MIN, Policy.OPACITY_MAX),
        rise = surface.rise,
        life = math.clamp(surface.life * lifeScale, Policy.LIFE_MIN, Policy.LIFE_MAX),
    }
end

-- First inactive slot inside the current budget, or nil when the pool is
-- saturated. Never steals a live puff, so a burst cannot flash older ones.
function Policy.slot(active, budget)
    if type(active) ~= "table" or not finite(budget) then return nil end
    local limit = math.min(math.floor(budget), Policy.MAX_PUFFS)
    for index = 1, limit do
        if active[index] ~= true then return index end
    end
    return nil
end

return Policy
