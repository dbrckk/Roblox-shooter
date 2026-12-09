-- IRON YARD / end-of-match podium policy regression (pure Luau).
local Policy = require("../src/shared/PodiumPolicy")

local function row(name, kills, rank, userId, bot, members)
    return {
        name = name, eliminations = kills, rank = rank,
        userId = userId, bot = bot, members = members,
    }
end

assert(Policy.MAX_ENTRIES == 3 and Policy.DURATION > 2 and Policy.DURATION < 6)

-- Visibility: completed FFA only.
assert(Policy.shouldShow("RESULTS", false, "FFA", 3), "FFA results show the podium")
assert(not Policy.shouldShow("LIVE", false, "FFA", 3), "Only RESULTS may show it")
assert(not Policy.shouldShow("RESULTS", true, "FFA", 3), "Practice never shows it")
assert(not Policy.shouldShow("RESULTS", false, "DUEL", 2), "Duels keep their card")
assert(Policy.shouldShow("RESULTS", false, nil, 3),
    "A missing mode falls back to the FFA behaviour")
assert(not Policy.shouldShow("RESULTS", false, "FFA", 0), "Empty standings hide it")
assert(not Policy.shouldShow("RESULTS", false, "FFA", "3"), "String counts are ignored")

-- Normal top three: order, heights and accents follow the frozen ranks.
local decoded = {
    row("Raven", 15, 1, 42),
    row("Moss", 11, 2, 77),
    row("Ash", 9, 3, 90),
    row("Late", 1, 4, 91),
}
local entries = Policy.entries(decoded, 42)
assert(#entries == 3, "Always at most three podium entries")
assert(entries[1].name == "Raven" and entries[1].place == 1 and entries[1].kills == 15)
assert(entries[1].own == true, "The local player is highlighted")
assert(entries[1].height > entries[2].height and entries[2].height > entries[3].height,
    "Podium bars descend with the place")
assert(entries[3].height > 0)

-- Ties share the same competition rank and bar height.
local tied = Policy.entries({
    row("A", 15, 1, 1),
    row("B", 15, 1, 2),
    row("C", 4, 3, 3),
}, 2)
assert(tied[1].place == 1 and tied[2].place == 1, "A tied first place keeps rank 1")
assert(tied[1].height == tied[2].height and tied[2].own == true)

-- Bots never own a row, and 2v2 team members are recognised.
local bot = Policy.entries({ row("[BOT] VX", 4, 1, 0, true) }, 0)
assert(bot[1].bot == true and bot[1].own == false, "A bot never owns the podium")
local team = Policy.entries({
    row("ALPHA", 4, 1, 500, false, { 500, 501 }),
    row("BRAVO", 2, 2, 600, false, { 600, 601 }),
}, 501)
assert(team[1].own and not team[2].own, "A 2v2 teammate sees their team marked")

-- Hostile payloads never reach the UI.
assert(#Policy.entries(nil, 1) == 0)
assert(#Policy.entries("x", 1) == 0)
assert(#Policy.entries({ "garbage", 3, true }, 1) == 0)
assert(#Policy.entries({ row("", 1, 1, 1), row("   ", 1, 1, 1), row(7, 1, 1, 1) }, 1) == 0,
    "Blank or non-string names are dropped")
assert(#Policy.entries({ row("A", 1, 1, 1) }, "1") == 1, "Non-numeric local id tolerated")
local studio = Policy.entries({ row("Studio", 3, 1, -7) }, -7)
assert(studio[1].own, "Studio negative ids still identify the player")

local corrupt = Policy.entries({
    row("NaN", 0 / 0, 0 / 0, 1),
    row("Inf", 1 / 0, 1 / 0, 2),
    row("Fraction", 12.9, -3, 3),
}, 1)
assert(corrupt[1].kills == 0 and corrupt[1].place == 1)
assert(corrupt[2].kills == 0 and corrupt[2].place == 2)
assert(corrupt[3].kills == 12 and corrupt[3].place == 3,
    "Fractional kills floor and out-of-range ranks fall back to the received order")

local capped = {}
for index = 1, 12 do capped[index] = row("P" .. index, index, index, index) end
assert(#Policy.entries(capped, 2) == 3, "The podium is capped at three")

assert(Instance == nil and game == nil, "PodiumPolicy must stay pure")
print("IRON YARD podium policy: FFA gating, top three, ties and hostile data OK")
