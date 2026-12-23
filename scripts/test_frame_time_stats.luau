local Stats = require("../src/shared/FrameTimeStats")
local function eq(a, e, n)
    local ok = (type(e) == "number" and math.abs(a - e) < 1e-6) or a == e
    assert(ok, (n or "valeur") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a))
end
local state = Stats.create(100)
for i = 1, 100 do assert(Stats.push(state, i)) end
local s = Stats.summary(state)
eq(s.count, 100); eq(s.p50, 50); eq(s.p95, 95); eq(s.p99, 99); eq(s.worst, 100); eq(s.avg, 50.5)
eq(Stats.budgetMs(false), 16.7); eq(Stats.budgetMs(true), 33.3)
eq(Stats.verdict(s, false), false); eq(Stats.verdict({ count = 10, p95 = 15 }, false), true)
assert(not Stats.push(state, 0) and not Stats.push(state, -1) and not Stats.push(state, 0 / 0) and not Stats.push(state, 2000))
eq(state.count, 100)
local empty = Stats.create(8)
eq(Stats.summary(empty).count, 0); eq(Stats.summary(empty).p95, 0); eq(Stats.verdict(Stats.summary(empty), true), false)
for i = 1, 12 do Stats.push(empty, i) end
eq(empty.count, 8); eq(Stats.summary(empty).worst, 12)
print("IRON YARD frame time stats: OK")
