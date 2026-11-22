local D = require("../src/server/DuelDiagnostics")

assert(not D.enabled() and D.snapshot() == nil)
assert(not D.open({ series = 1 }, 2))
D.enable(true)
assert(D.enabled() and #D.snapshot() == 0)
assert(not D.hit("A", "Pistol", true, 3), "Opening PERF mid-bout must not invent a start time")

local info = { series = 1, bout = 1, arena = "SORTING", size = 2, pads = {2, 1} }
assert(D.open(info, 10))
assert(not D.hit("B", "Pistol", true, 9))
assert(D.hit("B", "Pistol", false, 11.5))
assert(D.hit("A", "AssaultRifle", true, 12.5))
assert(D.finish("A", "ELIMINATION", 13))
local entry = D.snapshot()[1]
assert(entry.seconds == 3 and entry.firstHitSeconds == 1.5)
assert(entry.winner == "A" and entry.winnerPads[1] == 2)
assert(entry.weapon == "AssaultRifle")
assert(not D.finish("A", "ELIMINATION", 15))

info.bout, info.size, info.pads = 2, 4, {1, 2, 3, 4}
assert(D.open(info, 20))
assert(D.hit("A", "Knife", true, 21))
assert(D.finish("B", "SURVIVORS", 100))
entry = D.snapshot()[2]
assert(entry.weapon == nil and entry.reason == "SURVIVORS")
assert(table.concat(entry.winnerPads, ",") == "2,4")

assert(D.open(info, 101))
D.cancel()
assert(not D.finish("B", "ELIMINATION", 102), "An aborted bout is never reported as completed")
for i = 1, 30 do
    info.bout = i
    assert(D.open(info, i * 10))
    assert(D.finish("DRAW", "HEALTH_TIE", i * 10 + 4))
end
local history = D.snapshot()
assert(#history == 24 and history[1].bout == 7 and history[24].bout == 30)
assert(history[24].firstHitSeconds == nil and #history[24].winnerPads == 0)
D.enable(false)
assert(D.snapshot() == nil)
D.enable(true)
assert(#D.snapshot() == 0, "Reports from a previous PERF activation are cleared")
print("IRON YARD duel diagnostics: opted-in timings, winner pads, decisive weapon and history cap OK")
