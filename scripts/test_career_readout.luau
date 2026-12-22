-- Pure shared podium and mobile career status regression.
local R = require("../src/shared/CareerReadout")
local Finishes = require("../src/shared/OperatorFinishes")
local Ledger = require("../src/server/ProgressionLedger")
local function eq(x, y, reason) assert(x == y, reason .. ": " .. tostring(x)) end
eq(R.save("ONLINE", 570, 570).tone, "saved", "Saved only when equal")
eq(R.save("ONLINE", 570, 420).pending, 150, "Unsaved delta")
eq(R.save("ONLINE", 570, 420).compact, "150 XP PENDING", "Android compact")
eq(R.save("ONLINE", 420, 570).label, "CAREER / SYNCING...", "Replication reordering")
eq(R.save("ONLINE", 420, 570).tone, "pending", "No false saved badge")
eq(R.save("LOADING", 1, 0).tone, "pending", "Loading")
eq(R.save("STUDIO", 120, 0).label, "STUDIO / SESSION ONLY", "Studio")
eq(R.save("LOCKED", 120, 0).label, "SAVE BUSY / RETRYING", "Lease conflict")
for _, status in ipairs({"UNAVAILABLE", "RETRYING", "CLOSED"}) do
    eq(R.save(status, 120, 120).tone, "warning", "No offline success")
end
eq(R.save(nil, 120, 120).tone, "warning", "Missing status")
eq(R.save("ONLINE", 0, 0).tone, "saved", "Empty career")
eq(R.save("ONLINE", 1.99, 1.1).tone, "saved", "Integer semantics")
for _, bad in ipairs({-1, math.huge, 0/0}) do
    eq(R.count(bad), 0, "Bad count")
end
eq(R.count(nil), 0, "Absent value")
eq(R.count(99.9), 99, "Truncate")
local rank = R.rank(125, 1)
eq(rank.toNext, 125, "Remaining to rank 2")
eq(rank.fraction, 0.5, "Rank bar 50%")
eq(R.rank(0, 1).toNext, 250, "First milestone")
eq(R.rank(250, 2).toNext, 750, "Rank 2 target")
eq(R.rank(999, 2).toNext, 1, "Just before level 3")
local top = R.rank(250 * 999 * 999, 1000)
assert(top.maxed and top.fraction == 1 and top.toNext == 0)
eq(R.rank(0, 0).rank, 1, "Minimum rank")
eq(R.rank(0/0, 1).fraction, 0, "Corrupt XP bar safe")
eq(R.finishGoal("LOADING", 0, Finishes.nextUnlock(1)), "FINISHES LOADING",
    "No cosmetic target until career state is known")
local reached = { {1000, 3}, {6250, 6}, {20250, 10}, {49000, 15} }
for _, reward in ipairs(reached) do
    local threshold, targetLevel = reward[1], reward[2]
    local before = Ledger.levelForXP(threshold - 1)
    local at = Ledger.levelForXP(threshold)
    local nextFinish = Finishes.nextUnlock(before)
    assert(at == targetLevel and nextFinish.level == at)
    eq(R.finishGoal("ONLINE", threshold - 1, nextFinish),
        nextFinish.name .. " · 1 XP LEFT", "Uses the server rank threshold")
    eq(R.finishGoal("ONLINE", threshold, nextFinish),
        nextFinish.name .. " · RANK SYNCING", "XP may arrive before its rank")
    assert(Finishes.forLevel(at).name == nextFinish.name, "Server rank activates the exact finish")
    assert(R.finishGoal("ONLINE", threshold, Finishes.nextUnlock(at))
        ~= nextFinish.name .. " · RANK SYNCING")
end
eq(R.finishGoal("ONLINE", 49000, Finishes.nextUnlock(15)), "ALL RANK FINISHES UNLOCKED",
    "Last finish reached")
print("IRON YARD career save status, podium and rank readout regression: OK")

local Language = require("../src/shared/MatchLanguage")
local french = {GetAttribute = function() return "FR" end}
local function translate(key) return Language.text(french, key) end
eq(R.save("ONLINE", 5, 0, translate).label, "CARRIÈRE / 5 XP EN ATTENTE", "Translate before formatting")
local accuracy = R.matchAccuracy("9,2,3", 9)
eq(accuracy.hits, 2, "Confirmed hits")
eq(accuracy.shots, 3, "Accepted shots")
eq(accuracy.percent, 67, "Rounded precision")
eq(R.matchAccuracy("9,0,3", 9).percent, 0, "Missed shots count")
eq(R.matchAccuracy("9,0,0", 9).shots, 0, "No shots fired")
eq(R.matchAccuracy("9,2,3", 10), nil, "Ignore previous match on rematch")
eq(R.matchAccuracy("10,1,1", 9), nil, "Ignore next result arriving before snapshot")
eq(R.matchAccuracy("9,2,1", 9), nil, "Reject impossible precision")
eq(R.matchAccuracy("9,1,invalid", 9), nil, "Reject malformed summary")
eq(R.matchAccuracy(nil, 9), nil, "Late arrivals and cancelled games have no summary")
