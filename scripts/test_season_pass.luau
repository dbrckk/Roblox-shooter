local P = require("../src/shared/SeasonPass")
local C = require("../src/shared/Cosmetics")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
eq(P.tierFor(0), 0); eq(P.tierFor(99), 0); eq(P.tierFor(100), 1)
eq(P.tierFor(P.MAX_TIER * P.XP_PER_TIER), P.MAX_TIER); eq(P.tierFor(999999), P.MAX_TIER)
eq(P.tierFor(-5), 0); eq(P.tierFor(0 / 0), 0); eq(P.tierFor("x"), 0)
eq(P.season(0), 0); eq(P.season(P.SEASON_SECONDS - 1), 0); eq(P.season(P.SEASON_SECONDS), 1)
for tier = 1, P.MAX_TIER do
    local reward = P.reward(tier)
    assert(reward, "récompense palier " .. tier)
    if reward.kind == "scrap" then
        assert(type(reward.amount) == "number" and reward.amount > 0 and reward.amount % 1 == 0)
    else
        eq(reward.kind, "item", "type")
        assert(C.get(reward.itemId) and not C.isDefault(reward.itemId), "item " .. tostring(reward.itemId))
    end
end
eq(P.reward(0), nil); eq(P.reward(31), nil); eq(P.reward("x"), nil)
eq(P.xpForEvents({}), 0); eq(P.xpForEvents(nil), 0); eq(P.xpForEvents({ elimination = 0 / 0 }), 0)
eq(P.xpForEvents({ match = 1 }), 30); eq(P.xpForEvents({ victory = 1, elimination = 5 }), 180)
eq(P.xpForEvents({ elimination = 1000, headshot = 1000, match = 1000, victory = 1000 }), 1500)
print("IRON YARD season pass: OK")
