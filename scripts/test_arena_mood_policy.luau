local Mood = require("../src/shared/ArenaMoodPolicy")
local expected = { "YARD", "SORTING", "FOUNDRY", "SKY", "DOCK" }
local seen = {}
for _, arena in ipairs(expected) do
    local m = Mood.get(arena)
    assert(type(m) == "table", "mood " .. arena)
    assert(m.exposure >= -0.15 and m.exposure <= 0.15, arena .. " exposure")
    assert(m.saturation >= 0.90 and m.saturation <= 1.10, arena .. " saturation")
    assert(m.density >= 0.80 and m.density <= 1.25, arena .. " density")
    assert(m.haze >= -0.05 and m.haze <= 0.10, arena .. " haze")
    local key = string.format("%.2f|%.2f|%.2f|%.2f", m.exposure, m.saturation, m.density, m.haze)
    assert(not seen[key], "arena moods must be distinct: " .. arena)
    seen[key] = arena
end
assert(Mood.get("YARD") == Mood.get(nil), "nil falls back to YARD")
assert(Mood.get("UNKNOWN") == Mood.get("YARD"), "unknown arena falls back to YARD")
assert(Mood.get(123) == Mood.get("YARD"), "invalid arena falls back to YARD")
assert(Mood.get("FOUNDRY").density > 1, "foundry is dustier than neutral")
assert(Mood.get("SKY").density < 1, "sky depot is clearer than neutral")
print("IRON YARD arena mood policy: OK")
