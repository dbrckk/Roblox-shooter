-- IRON YARD / pure per-arena ambient particle budgets and motion factors.
-- Client-only cosmetics: never creates collision, queries, lights or gameplay state.
local Policy = {}

Policy.MAX_PARTS = 10
Policy.FADE_IN = 0.15
Policy.FADE_OUT = 0.40

-- Per-arena identity: suspended dust in the freight yard and the sorting bay,
-- rising embers in the foundry, thin high-altitude mist at Sky Depot and sea
-- mist at Dry Dock. Every value is bounded and read once per pooled mote.
local PROFILES = {
    YARD = { kind = "DUST", red = 206, green = 199, blue = 184, size = 0.14,
        opacity = 0.40, rise = 0.22, drift = 0.55, life = 2.8 },
    SORTING = { kind = "DUST", red = 204, green = 212, blue = 206, size = 0.12,
        opacity = 0.36, rise = 0.16, drift = 0.70, life = 2.6 },
    FOUNDRY = { kind = "EMBER", red = 255, green = 171, blue = 92, size = 0.10,
        opacity = 0.62, rise = 1.05, drift = 0.30, life = 1.8 },
    SKY = { kind = "MIST", red = 226, green = 236, blue = 242, size = 0.28,
        opacity = 0.26, rise = -0.18, drift = 1.25, life = 3.0 },
    DOCK = { kind = "MIST", red = 198, green = 216, blue = 222, size = 0.32,
        opacity = 0.24, rise = 0.10, drift = 0.45, life = 3.4 },
}

-- ECO stays absolutely clear of ambient geometry. Every other preset stays
-- inside the same fixed pool and never exceeds Policy.MAX_PARTS.
local BUDGET = {
    ["ECO|false"] = 0, ["ECO|true"] = 0,
    ["BALANCED|false"] = 5, ["QUALITY|false"] = 8,
    ["BALANCED|true"] = 3, ["QUALITY|true"] = 4,
}
local INTERVAL = {
    ["ECO|false"] = 0, ["ECO|true"] = 0,
    ["BALANCED|false"] = 0.42, ["QUALITY|false"] = 0.30,
    ["BALANCED|true"] = 0.75, ["QUALITY|true"] = 0.55,
}

local GOLDEN = 0.6180339887498949
local PLASTIC = 0.7548776662466927
local SILVER = 0.5698402909980532

local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

local function bucket(preset, isTouch)
    if preset == "ECO" then return "ECO|false" end
    if preset == "QUALITY" then return "QUALITY|" .. tostring(isTouch == true) end
    return "BALANCED|" .. tostring(isTouch == true)
end

function Policy.profile(arena)
    if type(arena) == "string" and PROFILES[arena] then return PROFILES[arena] end
    return PROFILES.YARD
end

function Policy.budget(preset, isTouch)
    return BUDGET[bucket(preset, isTouch)] or 0
end

function Policy.interval(preset, isTouch)
    return INTERVAL[bucket(preset, isTouch)] or 0
end

-- Recycle only an expired slot. A saturated pool skips the emission rather
-- than cutting short a mote that is still visible.
function Policy.claim(slots, now, cap)
    if type(slots) ~= "table" or not finite(now) or now < 0
        or not finite(cap) or cap % 1 ~= 0
        or cap < 1 or cap > Policy.MAX_PARTS
        or (slots.lastAt and now < slots.lastAt) then return nil end

    local index = nil
    for i = 1, math.min(#slots, cap) do
        if slots[i].expiresAt <= now then
            index = i
            break
        end
    end
    if not index and #slots < cap then
        index = #slots + 1
        slots[index] = {}
    end
    if not index then return nil end

    slots.lastAt = now
    return slots[index], index
end

-- An arena swap or an ECO switch releases every visible mote at once so the
-- next area can reuse the same bounded Parts without waiting for expiry.
function Policy.retireAll(slots)
    if type(slots) ~= "table" then return 0 end
    local retired = 0
    for _, slot in ipairs(slots) do
        if type(slot) == "table" and slot.expiresAt and slot.expiresAt > 0 then
            slot.expiresAt = 0
            retired += 1
        end
    end
    return retired
end

-- Linear travel progress in [0, 1], or nil once the mote has expired or
-- dropped out of the active quality budget.
function Policy.sample(slot, now, visible)
    if type(slot) ~= "table" or visible ~= true or not finite(now)
        or not finite(slot.startedAt) or not finite(slot.expiresAt)
        or now < slot.startedAt or now >= slot.expiresAt then return nil end
    local life = slot.expiresAt - slot.startedAt
    if life <= 0 then return nil end
    return math.clamp((now - slot.startedAt) / life, 0, 1)
end

-- Soft fade-in, long linear middle and soft fade-out. Purely visual opacity.
function Policy.fade(progress)
    if not finite(progress) then return 0 end
    local t = math.clamp(progress, 0, 1)
    return math.clamp(math.min(1, t / Policy.FADE_IN, (1 - t) / Policy.FADE_OUT), 0, 1)
end

-- Deterministic golden-ratio sequence: no Random instance and no per-emission
-- table allocation. Offsets stay in a bounded ring around the camera.
function Policy.spawnOffset(index)
    if not finite(index) then index = 1 end
    local i = math.max(1, math.floor(index))
    local angle = ((i * GOLDEN) % 1) * math.pi * 2
    local radius = 7 + ((i * PLASTIC) % 1) * 13
    local height = -2.5 + ((i * SILVER) % 1) * 8
    return math.cos(angle) * radius, height, math.sin(angle) * radius
end

function Policy.driftDirection(index)
    if not finite(index) then index = 1 end
    local i = math.max(1, math.floor(index))
    local angle = ((i * PLASTIC) % 1) * math.pi * 2
    return math.cos(angle), math.sin(angle)
end

return Policy
