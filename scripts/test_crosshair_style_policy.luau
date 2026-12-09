-- Pure crosshair personalization policy: palette, bounds, geometry, dots.
local P = require("../src/shared/CrosshairStylePolicy")

local function same(a, b)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end

-- Dimension sizes: five colors, three gaps, dot OFF/ON.
local counts = P.count()
assert(counts.color == 5 and counts.gap == 3 and counts.dot == 2)
assert(P.count("COLOR") == 5)
assert(P.count("gap") == 3)
assert(P.count("DOT") == 2)
assert(P.count("SHAPE") == 0)
assert(P.count(42) == 0)

local labels = P.labels()
assert(labels.color == "COLOR" and labels.gap == "GAP" and labels.dot == "CENTER DOT")

local palette = {
    { { 247, 244, 235 }, "BONE" },
    { { 240, 201, 120 }, "AMBER" },
    { { 176, 232, 192 }, "MINT" },
    { { 150, 218, 235 }, "CYAN" },
    { { 245, 140, 132 }, "CRIMSON" },
}
for index, entry in ipairs(palette) do
    local style = P.style(index, 2, 1)
    assert(style.colorIndex == index and style.colorName == entry[2])
    assert(same(style.color, entry[1]), "Palette entry mismatch: " .. entry[2])
    assert(style.color ~= entry[1], "Style must not leak the shared palette table")
    assert(same(style.outline, { 31, 37, 36 }), "Contour is fixed for every color")
    assert(same(style.adsDot.color, entry[1]), "ADS dot mirrors the chosen color")
end

-- Safe defaults: no attribute, NaN or out-of-range values.
local defaults = P.defaults()
assert(defaults.colorIndex == 1 and defaults.gapIndex == 2 and defaults.dotIndex == 0)
local fallback = P.style()
assert(fallback.colorName == "BONE" and fallback.gapName == "STANDARD" and fallback.dotIndex == 0)
assert(P.style(0/0, 0/0, 0/0).colorIndex == 1, "NaN color falls back to BONE")
assert(P.style(math.huge, -math.huge, math.huge).gapIndex == 2, "Infinite input is safe")
assert(P.style("AMBER", nil, true).colorIndex == 1, "Non-numeric input is ignored")
assert(P.style(0, 0, -4).gapIndex == 1 and P.style(0, 0, -4).dotIndex == 0)
assert(P.style(99, 99, 99).colorIndex == 5)
assert(P.style(-12, -12, 8).gapIndex == 1, "Negative gap index clamps to TIGHT")
assert(P.style(2.4, 1.6, 0.4).colorIndex == 2 and P.style(2.4, 1.6, 0.4).gapIndex == 2,
    "Finite fractional indexes round to the nearest option")
assert(P.style(2.4, 1.6, 0.4).dotIndex == 0)
assert(P.style(3.5, 3, 0.6).dotIndex == 1, "Dot values round to ON")

-- Exact gaps, branch lengths, thickness and the four signed bars.
local gaps = { { 9, 10, "TIGHT" }, { 15, 12, "STANDARD" }, { 21, 14, "WIDE" } }
for index, expected in ipairs(gaps) do
    local style = P.style(2, index, 0)
    assert(style.gap == expected[1] and style.length == expected[2])
    assert(style.gapName == expected[3])
    assert(style.thickness == 2)
    assert(#style.lines == 4)
    local top, bottom, left, right = table.unpack(style.lines)
    assert(top.name == "Top" and top.w == 2 and top.h == expected[2])
    assert(top.x == 0 and top.y == -expected[1])
    assert(bottom.name == "Bottom" and bottom.w == 2 and bottom.h == expected[2])
    assert(bottom.x == 0 and bottom.y == expected[1])
    assert(left.name == "Left" and left.w == expected[2] and left.h == 2)
    assert(left.x == -expected[1] and left.y == 0)
    assert(right.name == "Right" and right.w == expected[2] and right.h == 2)
    assert(right.x == expected[1] and right.y == 0)
    assert(style.adsDot.size == 3, "ADS point keeps its calibrated size")
    assert(style.center.size == 3)
end

-- Center dot is OFF by default and only ON when explicitly requested.
assert(P.style(1, 2, 0).center.visible == false)
assert(P.style(1, 2, 1).center.visible == true)
assert(P.style(1, 2, 1).dotIndex == 1)
assert(P.style(1, 2, 0).center.visible ~= P.style(1, 2, 1).center.visible)

-- Cyclic navigation used by the SET steppers.
assert(P.nextIndex("COLOR", 5, 1) == 1, "COLOR wraps forward")
assert(P.nextIndex("COLOR", 1, -1) == 5, "COLOR wraps backward")
assert(P.nextIndex("GAP", 3, 1) == 1)
assert(P.nextIndex("GAP", 1, -1) == 3)
assert(P.nextIndex("DOT", 1, 1) == 0 and P.nextIndex("DOT", 0, -1) == 1)
assert(P.nextIndex("DOT", 0/0, 1) == 1, "Invalid dot index starts from OFF")
assert(P.nextIndex("COLOR", 0/0, 1) == 2, "Invalid color index starts from BONE")
assert(P.nextIndex("COLOR", 3, 0/0) == 3, "Non-finite delta keeps the option")
assert(P.nextIndex("SHAPE", 1, 1) == 0)

-- Every call returns an independent snapshot (no shared mutable state).
local a = P.style(2, 2, 1)
a.lines[1].h = 999
a.color[1] = 0
assert(P.style(2, 2, 1).lines[1].h == 12 and P.style(2, 2, 1).color[1] == 240)

-- Purity: the module only exposes functions and plain data.
local exposed = 0
for name, value in pairs(P) do
    assert(type(value) == "function", "Unexpected exported value: " .. tostring(name))
    exposed += 1
end
assert(exposed == 5, "Policy API stays small and explicit")

print("IRON YARD crosshair style: 5 colors, 3 gaps, center dot and safe bounds OK")
