local L = require("../src/shared/LeaderboardPolicy")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
assert(L.canPublish({ season = 5, elo = 1000, games = 3 }, 5))
assert(not L.canPublish({ season = 4, elo = 1000, games = 3 }, 5))
assert(not L.canPublish({ season = 5, elo = 1000, games = 0 }, 5))
assert(not L.canPublish({ season = 5, elo = -1, games = 3 }, 5))
assert(not L.canPublish({ season = 5, elo = 99999, games = 3 }, 5))
assert(not L.canPublish(nil, 5))
local rows = L.format({
    { userId = 10, value = 1100 },
    { userId = 20, value = 1300 },
    { userId = 30, value = 1100 },
    { userId = -1, value = 9999 },
    { userId = 40, value = "high" },
}, 10)
eq(#rows, 3); eq(rows[1].userId, 20); eq(rows[1].rank, 1); eq(rows[1].elo, 1300)
eq(rows[2].userId, 10); eq(rows[3].userId, 30); eq(rows[3].rank, 3)
eq(#L.format({ { userId = 1, value = 1000 }, { userId = 2, value = 900 } }, 1), 1, "limite")
eq(#L.format(nil, 10), 0)
eq(L.displayName("Nova", 42), "Nova"); eq(L.displayName(nil, 42), "OPERATOR 42")
eq(L.displayName("", 7), "OPERATOR 7")
print("IRON YARD leaderboard policy: OK")
