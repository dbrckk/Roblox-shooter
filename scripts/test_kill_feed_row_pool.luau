-- IRON YARD / pure elimination-row free-list regression.
-- Proves the kill feed recycles a fixed number of GUI rows instead of
-- allocating per elimination.
local Pool = require("../src/shared/KillFeedRowPool")

local state = Pool.create(4)
assert(state.capacity == 4 and Pool.count(state) == 0)
local first = Pool.acquire(state)
local second = Pool.acquire(state)
local third = Pool.acquire(state)
local fourth = Pool.acquire(state)
assert(first == 1 and second == 2 and third == 3 and fourth == 4, "slots in order")
assert(Pool.acquire(state) == nil, "a full pool never allocates a fifth row")
assert(Pool.count(state) == 4)

assert(Pool.release(state, second) == true)
assert(Pool.count(state) == 3)
assert(Pool.acquire(state) == 2, "the freed slot is reused first")
assert(Pool.release(state, 2) == true)
assert(Pool.release(state, 2) == false, "a slot cannot be released twice")
assert(Pool.count(state) == 3)

for _, bad in ipairs({ 0, 5, 2.5, -1, 99 }) do
    assert(Pool.release(state, bad) == false, "invalid slot " .. tostring(bad))
end
assert(Pool.release(state, "1") == false and Pool.release(state, nil) == false)
assert(Pool.release(nil, 1) == false and Pool.release({}, 1) == false)
assert(Pool.acquire(nil) == nil and Pool.acquire({}) == nil)
assert(Pool.count(nil) == 0)

-- Degenerate capacities stay safe.
for _, bad in ipairs({ 0, -3, 0 / 0, math.huge, -math.huge }) do
    local empty = Pool.create(bad)
    assert(empty.capacity == 0, "invalid capacity is clamped to zero")
    assert(Pool.acquire(empty) == nil)
    assert(Pool.release(empty, 1) == false)
end
assert(Pool.create(nil).capacity == 0)
assert(Pool.create("4").capacity == 0)
assert(Pool.create(2.9).capacity == 2)
assert(Pool.create(99).capacity == Pool.MAX_CAPACITY, "capacity is capped")

-- 10 000 eliminations at capacity 4: at most four widgets are ever live and
-- a saturated pool always frees the oldest row before reusing its slot.
local pool = Pool.create(4)
local live = {}
local allocations, reused = 0, 0
for elimination = 1, 10000 do
    local slot = Pool.acquire(pool)
    if not slot then
        local oldest = table.remove(live)
        assert(oldest, "a full pool always has an oldest live row")
        assert(Pool.release(pool, oldest) == true)
        reused += 1
        slot = Pool.acquire(pool)
    end
    assert(slot, "a slot must be available after recycling")
    if elimination <= 4 then allocations += 1 end
    table.insert(live, 1, slot)
    assert(#live <= 4 and Pool.count(pool) <= 4, "live rows stay bounded")
end
assert(allocations == 4, "only the first four rows are ever allocated")
assert(reused == 10000 - 4, "later eliminations recycle an existing row")
assert(Pool.count(pool) == 4)

Pool.reset(pool)
assert(Pool.count(pool) == 0 and Pool.acquire(pool) == 1)
Pool.reset(nil)

print("IRON YARD kill feed row pool: OK")
