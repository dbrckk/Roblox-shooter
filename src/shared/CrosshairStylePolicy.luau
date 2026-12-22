-- IRON YARD / local-only crosshair personalization. No Roblox instances,
-- services, remotes or gameplay authority: the HUD applies this pure data.
local Policy = {}

-- Industrial palette shared with the existing combat HUD identity.
local COLORS = {
    { name = "BONE", rgb = { 247, 244, 235 } },
    { name = "AMBER", rgb = { 240, 201, 120 } },
    { name = "MINT", rgb = { 176, 232, 192 } },
    { name = "CYAN", rgb = { 150, 218, 235 } },
    { name = "CRIMSON", rgb = { 245, 140, 132 } },
}
-- The dark contour is fixed so every color stays readable on bright sand,
-- metal catwalks and muzzle flash frames.
local OUTLINE = { 31, 37, 36 }
local THICKNESS = 2
local DOT_SIZE = 3

-- Branch length grows with the gap so the four bars keep their proportions.
local GAPS = {
    { name = "TIGHT", gap = 9, length = 10 },
    { name = "STANDARD", gap = 15, length = 12 },
    { name = "WIDE", gap = 21, length = 14 },
}

local LABELS = { color = "COLOR", gap = "GAP", dot = "CENTER DOT" }
local COUNTS = { COLOR = #COLORS, GAP = #GAPS, DOT = 2 }
local DEFAULT_COLOR = 1
local DEFAULT_GAP = 2
local DEFAULT_DOT = 0
local FIRST = { COLOR = 1, GAP = 1, DOT = 0 }

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) ~= math.huge
end

local function boundedIndex(value, count, fallback)
    if not finite(value) then return fallback end
    return math.clamp(math.floor(value + 0.5), 1, count)
end

local function boundedDot(value)
    if not finite(value) then return DEFAULT_DOT end
    return math.clamp(math.floor(value + 0.5), 0, 1)
end

local function copyColor(channels)
    return { channels[1], channels[2], channels[3] }
end

-- Exact geometry applied to the four hip-fire bars. Offsets are signed
-- pixel offsets from screen center; sizes are pixel offsets as well.
local function lineGeometry(gap, length)
    return {
        { name = "Top", w = THICKNESS, h = length, x = 0, y = -gap },
        { name = "Bottom", w = THICKNESS, h = length, x = 0, y = gap },
        { name = "Left", w = length, h = THICKNESS, x = -gap, y = 0 },
        { name = "Right", w = length, h = THICKNESS, x = gap, y = 0 },
    }
end

function Policy.count(kind)
    if kind == nil then
        return { color = COUNTS.COLOR, gap = COUNTS.GAP, dot = COUNTS.DOT }
    end
    if type(kind) ~= "string" then return 0 end
    return COUNTS[string.upper(kind)] or 0
end

function Policy.labels()
    return { color = LABELS.color, gap = LABELS.gap, dot = LABELS.dot }
end

function Policy.defaults()
    return { colorIndex = DEFAULT_COLOR, gapIndex = DEFAULT_GAP, dotIndex = DEFAULT_DOT }
end

-- Cycle within one dimension. A non-finite delta keeps the current option.
function Policy.nextIndex(kind, index, delta)
    local key = type(kind) == "string" and string.upper(kind) or nil
    local count = key and COUNTS[key] or 0
    if count <= 0 then return 0 end
    local first, fallback = FIRST[key], (key == "COLOR" and DEFAULT_COLOR)
        or (key == "GAP" and DEFAULT_GAP) or DEFAULT_DOT
    local current
    if key == "DOT" then
        current = boundedDot(index)
        if not finite(index) then current = fallback end
    else
        current = boundedIndex(index, count, fallback)
    end
    if not finite(delta) then return current end
    local step = math.floor(delta + 0.5)
    return first + ((current - first + step) % count)
end

-- Fully bounded style snapshot. Out-of-range or non-finite input never
-- reaches the HUD: callers always receive a usable color/gap/dot triple.
function Policy.style(colorIndex, gapIndex, dotIndex)
    local colorPos = boundedIndex(colorIndex, #COLORS, DEFAULT_COLOR)
    local gapPos = boundedIndex(gapIndex, #GAPS, DEFAULT_GAP)
    local dot = boundedDot(dotIndex)
    local color = COLORS[colorPos]
    local gap = GAPS[gapPos]
    return {
        colorIndex = colorPos,
        gapIndex = gapPos,
        dotIndex = dot,
        color = copyColor(color.rgb),
        colorName = color.name,
        outline = copyColor(OUTLINE),
        gap = gap.gap,
        gapName = gap.name,
        length = gap.length,
        thickness = THICKNESS,
        lines = lineGeometry(gap.gap, gap.length),
        center = { visible = dot == 1, size = DOT_SIZE, outline = copyColor(OUTLINE) },
        adsDot = { size = DOT_SIZE, outline = copyColor(OUTLINE), color = copyColor(color.rgb) },
    }
end

return Policy
