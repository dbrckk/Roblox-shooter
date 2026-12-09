-- IRON YARD / executable scoreboard policy matrix.
-- Pure module only: visibility gates, untrusted roster normalisation and
-- short labels. This never talks to Roblox services or remotes.
local Policy = require("../src/shared/ScoreboardPolicy")

local function row(name, kills, deaths, bot, userId, rank)
    return {
        name = name, eliminations = kills, deaths = deaths,
        bot = bot, userId = userId, rank = rank,
    }
end

-- 1. Visibility matrix: five active phases, never WAITING or unknown.
for _, phase in ipairs({ "COUNTDOWN", "LIVE", "RESULTS", "DUEL_PREP", "DUEL_BREAK" }) do
    assert(Policy.visible(phase, false, false, false),
        "Active phase must expose the board: " .. phase)
end
for _, phase in ipairs({ "WAITING", "", "NOWHERE", nil }) do
    assert(not Policy.visible(phase, false, false, false),
        "Inactive phase must hide the board: " .. tostring(phase))
end

-- 2. Any overlay or practice session always wins over the phase.
for _, phase in ipairs({ "COUNTDOWN", "LIVE", "RESULTS", "DUEL_PREP", "DUEL_BREAK" }) do
    assert(not Policy.visible(phase, true, false, false), "Briefing must hide the board")
    assert(not Policy.visible(phase, false, true, false), "Practice must hide the board")
    assert(not Policy.visible(phase, false, false, true), "Settings must hide the board")
    assert(not Policy.visible(phase, true, true, true), "Combined overlays must hide the board")
end
assert(not Policy.visible("LIVE", 1, 1, 1), "Truthy overlay flags are never trusted")

-- 3. Valid rows: order is preserved, own and bot identity are explicit.
local decoded = {
    row("Raven", 14, 3, false, 42, 1),
    row("Moss", 9, 5, false, 77, 2),
    row("[BOT] Ember", 9, 6, true, 77, 2),
    row("Ash", 2, 8, false, 90, 4),
}
local rows = Policy.rows(decoded, 42)
assert(#rows == 4, "All valid rows are kept")
assert(rows[1].name == "Raven" and rows[1].kills == 14 and rows[1].deaths == 3)
assert(rows[1].rank == 1 and rows[1].own == true and rows[1].bot == false)
assert(rows[2].own == false and rows[2].bot == false and rows[2].userId == 77)
assert(rows[3].bot == true and rows[3].own == false and rows[3].userId == 0,
    "A bot can never be marked as the local player")
assert(rows[4].rank == 4, "Received order is preserved even when ranks are non-contiguous")

-- 4. Own detection needs a valid local id and is never applied to bots.
local studio = Policy.rows({ row("StudioGuest", 3, 1, false, -7, 1) }, -7)
assert(studio[1].own == true and studio[1].userId == -7,
    "Studio negative ids still identify the local player")
assert(Policy.rows({ row("X", 1, 0, false, 42, 1) }, 0)[1].own == false,
    "A missing local id cannot own a row")
assert(Policy.rows({ row("X", 1, 0, false, 42, 1) }, "42")[1].own == false,
    "A non-numeric local id cannot own a row")

-- 4b. 2v2 rows are published once per team; both teammates must be recognised.
local team = {
    { name = "ALPHA", eliminations = 4, deaths = 1, bot = false,
        userId = 500, rank = 1, members = { 500, 501 } },
    { name = "BRAVO", eliminations = 2, deaths = 3, bot = false,
        userId = 600, rank = 2, members = { 600, 601 } },
}
local alphaMate = Policy.rows(team, 501)
local bravoMate = Policy.rows(team, 601)
assert(alphaMate[1].own and not alphaMate[2].own, "Co-teammate owns the captain row")
assert(bravoMate[2].own and not bravoMate[1].own, "Other team keeps its own row")
assert(alphaMate[1].members[1] == 500 and alphaMate[1].members[2] == 501,
    "Verified team members are preserved for the board")
local cappedMembers = Policy.rows({
    { name = "TEAM", eliminations = 0, deaths = 0, bot = false,
        userId = 700, rank = 1, members = { 700, 701, 702, 0 / 0, 700 } },
}, 702)
assert(#cappedMembers[1].members == 2 and cappedMembers[1].own == false,
    "Members are bounded, deduplicated and invalid ids never match")
local botMembers = Policy.rows({
    { name = "BOT TEAM", eliminations = 0, deaths = 0, bot = true,
        userId = 800, rank = 1, members = { 800 } },
}, 800)
assert(botMembers[1].own == false and #botMembers[1].members == 0,
    "A bot row can never claim team membership")

-- 5. Corrupt statistics are neutralised, never rendered raw.
local corrupt = Policy.rows({
    row("NaN", 0 / 0, 0 / 0, false, 1, 0 / 0),
    row("Infinity", 1 / 0, 1 / 0, false, 2, 1 / 0),
    row("Negative", -8, -3, false, 3, -4),
    row("Fraction", 12.9, 4.7, false, 4, 2.9),
    row("Huge", 1e12, 1e12, false, 5, 999),
    row("Strings", "8", "2", false, 6, "3"),
}, 1)
assert(corrupt[1].kills == 0 and corrupt[1].deaths == 0 and corrupt[1].rank == 1,
    "NaN statistics and rank fall back safely")
assert(corrupt[2].kills == 0 and corrupt[2].deaths == 0 and corrupt[2].rank == 2,
    "Infinite statistics and rank fall back safely")
assert(corrupt[3].kills == 0 and corrupt[3].deaths == 0 and corrupt[3].rank == 3,
    "Negative statistics clamp to zero and negative rank falls back")
assert(corrupt[4].kills == 12 and corrupt[4].deaths == 4 and corrupt[4].rank == 2,
    "Fractions are floored")
assert(corrupt[5].kills == Policy.MAX_STAT and corrupt[5].deaths == Policy.MAX_STAT
    and corrupt[5].rank == Policy.MAX_ROWS, "Huge values stay bounded")
assert(corrupt[6].kills == 8 and corrupt[6].deaths == 2 and corrupt[6].rank == 3,
    "Numeric strings are accepted and normalised")

-- 6. Invalid identities, names and non-table entries are dropped or replaced.
local names = Policy.rows({
    row("", 1, 0, false, 1, 1),
    row("   \n\t  ", 2, 0, false, 2, 2),
    row(12345, 3, 0, false, 3, 3),
    row("Amber   Steel", 4, 0, false, 4, 4),
    row("BadId", 5, 0, false, "not-a-number", 5),
    "garbage",
    12,
    row("AfterGarbage", 6, 0, false, 6, 6),
}, 1)
assert(#names == 6, "Non-table entries are skipped without shifting valid rows")
assert(names[1].name == "OPERATOR" and names[2].name == "OPERATOR",
    "Empty or whitespace-only names get a stable fallback")
assert(names[3].name == "OPERATOR", "Non-string names get a stable fallback")
assert(names[4].name == "Amber Steel", "Repeated whitespace is collapsed")
assert(names[5].userId == 0, "Malformed user ids become zero")
assert(names[6].name == "AfterGarbage" and names[6].rank == 6,
    "Valid rows after garbage keep their received position")

local longAscii = string.rep("A", 40)
local longUtf8 = string.rep("É", 30)
local bounded = Policy.rows({
    row(longAscii, 1, 0, false, 1, 1),
    row(longUtf8, 1, 0, false, 2, 2),
}, 1)
assert(#bounded[1].name == Policy.MAX_NAME_LENGTH, "ASCII names are bounded")
assert(utf8.len(bounded[2].name) == Policy.MAX_NAME_LENGTH,
    "UTF-8 names are bounded without splitting a character")

-- 7. Cap at 20 rows, even after invalid entries.
local many = {}
for index = 1, 40 do
    many[index] = row("P" .. index, index, 0, false, index, index)
end
assert(#Policy.rows(many, 1) == Policy.MAX_ROWS, "Roster is capped at 20 rows")
local mixed = {}
for index = 1, 30 do
    mixed[index] = index % 3 == 0 and "garbage" or row("P" .. index, index, 0, false, index, index)
end
assert(#Policy.rows(mixed, 1) == Policy.MAX_ROWS,
    "Cap applies to valid rows after invalid entries are skipped")

-- 8. Completely corrupt payloads always produce an empty, safe result.
assert(#Policy.rows(nil, 1) == 0, "Nil payload must be empty")
assert(#Policy.rows(3, 1) == 0, "Number payload must be empty")
assert(#Policy.rows("text", 1) == 0, "String payload must be empty")
assert(#Policy.rows(true, 1) == 0, "Boolean payload must be empty")
assert(#Policy.rows({}, 1) == 0, "Empty roster stays empty")

-- 9. Short, accurate labels.
assert(Policy.modeLabel("FFA", 2) == "FREE FOR ALL")
assert(Policy.modeLabel("DUEL", 2) == "1V1 DUEL")
assert(Policy.modeLabel("DUEL", 4) == "2V2 DUEL")
assert(Policy.modeLabel(nil, 2) == "MATCH")
assert(Policy.modeLabel("UNKNOWN", 4) == "MATCH")
assert(Policy.limitLabel("FFA", 15) == "FIRST TO 15 ELIMS")
assert(Policy.limitLabel("DUEL", 5) == "FIRST TO 5 ROUNDS")
assert(Policy.limitLabel("FFA", "20") == "FIRST TO 20 ELIMS")
assert(Policy.limitLabel("DUEL", nil) == "FIRST TO 5 ROUNDS")
assert(Policy.limitLabel("FFA", 0 / 0) == "FIRST TO 15 ELIMS")
assert(Policy.limitLabel("FFA", 1 / 0) == "FIRST TO 15 ELIMS")
assert(Policy.limitLabel("FFA", -4) == "FIRST TO 15 ELIMS")

print("IRON YARD scoreboard policy: visibility gates, 20-row safe roster, labels OK")
