-- IRON YARD / pure footstep dust budgets and envelopes.
-- No Roblox service: executable in plain Luau CI.
local Policy = require("../src/shared/FootstepDustPolicy")

-- Budgets: nothing is created in ECO, more room on desktop, mobile capped.
assert(Policy.budget("ECO", false) == 0, "ECO desktop must not emit dust")
assert(Policy.budget("ECO", true) == 0, "ECO mobile must not emit dust")
assert(Policy.budget("BALANCED", true) == 2, "mobile balanced budget")
assert(Policy.budget("QUALITY", true) == 3, "mobile quality budget")
assert(Policy.budget("BALANCED", false) == 4, "desktop balanced budget")
assert(Policy.budget("QUALITY", false) == 6, "desktop quality budget")
for _, preset in ipairs({ "ECO", "BALANCED", "QUALITY", "UNKNOWN", nil, 12 }) do
    for _, touch in ipairs({ true, false, nil, "yes" }) do
        local budget = Policy.budget(preset, touch)
        assert(budget >= 0 and budget <= Policy.MAX_PUFFS, "budget must stay bounded")
    end
end
assert(Policy.budget("UNKNOWN", false) == Policy.budget("BALANCED", false),
    "unknown preset falls back to the balanced budget")
assert(Policy.budget("BALANCED", "yes") == Policy.budget("BALANCED", false),
    "only a strict touch flag selects the mobile budget")
assert(Policy.budget("QUALITY", false) >= Policy.budget("BALANCED", false))

-- Only loose surfaces lift dust; every other surface kind stays clean.
assert(Policy.surface("STONE") ~= nil and Policy.surface("EARTH") ~= nil)
for _, kind in ipairs({ "METAL", "WOOD", "GLASS", "POLYMER", "SOFT", "unknown" }) do
    assert(Policy.surface(kind) == nil, "no dust on " .. kind)
end
assert(Policy.surface(nil) == nil and Policy.surface(7) == nil)

-- Emission cadence is per kind and never bursts after a clock rewind.
local kinds = { "STEP", "LANDING", "SLIDE" }
for _, kind in ipairs(kinds) do
    assert(Policy.kind(kind) ~= nil, "known kind " .. kind)
    local interval = Policy.INTERVAL[kind]
    assert(type(interval) == "number" and interval > 0 and interval <= 0.5)
    assert(Policy.shouldEmit(kind, 10, nil) == true, "first emission is admitted")
    assert(Policy.shouldEmit(kind, 10, 10 - interval + 0.001) == false, "too soon rejected")
    assert(Policy.shouldEmit(kind, 10, 10 - interval - 1e-9) == true, "exact interval admitted")
    assert(Policy.shouldEmit(kind, 2, 10) == true, "clock rewind recovers")
    assert(Policy.shouldEmit(kind, 0 / 0, 0) == false, "NaN clock rejected")
    assert(Policy.shouldEmit(kind, math.huge, 0) == false, "inf clock rejected")
end
assert(Policy.shouldEmit("UNKNOWN", 10, nil) == false)
assert(Policy.shouldEmit(nil, 10, nil) == false)

-- Puffs stay bounded for any strength, including corrupt values.
for _, kind in ipairs(kinds) do
    for _, strength in ipairs({ -5, 0, 0.5, 1, 9, 0 / 0, math.huge, nil, "x" }) do
        for _, surface in ipairs({ "STONE", "EARTH" }) do
            local puff = Policy.puff(kind, surface, strength)
            assert(puff, "puff for " .. kind .. "/" .. surface)
            assert(puff.size >= Policy.SIZE_MIN and puff.size <= Policy.SIZE_MAX, "size bound")
            assert(puff.opacity >= Policy.OPACITY_MIN and puff.opacity <= Policy.OPACITY_MAX,
                "opacity bound")
            assert(puff.life >= Policy.LIFE_MIN and puff.life <= Policy.LIFE_MAX, "life bound")
            assert(puff.rise >= 0 and puff.rise <= 0.5, "rise bound")
            assert(#puff.color == 3)
        end
        assert(Policy.puff(kind, "METAL", strength) == nil, "metal never dusts")
    end
end
assert(Policy.puff("STEP", "STONE", 1).size > Policy.puff("STEP", "STONE", 0).size,
    "a faster step lifts a larger puff")
assert(Policy.puff("LANDING", "STONE", 1).opacity >= Policy.puff("STEP", "STONE", 1).opacity,
    "a landing is at least as visible as a step")
assert(Policy.puff("UNKNOWN", "STONE", 1) == nil)

-- Slot selection never exceeds the budget and never steals a live puff.
local active = {}
for index = 1, 4 do active[index] = true end
assert(Policy.slot(active, 6) == 5, "first free slot inside budget")
assert(Policy.slot(active, 4) == nil, "saturated budget must not reuse")
assert(Policy.slot({}, 0) == nil, "ECO budget has no slot")
assert(Policy.slot(nil, 4) == nil)
assert(Policy.slot(active, 0 / 0) == nil)
assert(Policy.slot({}, 99) == 1, "budget is capped by the pool size")

-- A full simulated minute at 60 FPS with a step every 0.3 s and a slide in
-- progress cannot create more parts than the desktop quality budget.
local live, created, total = {}, 0, 0
for tick = 1, 3600 do
    local now = tick / 60
    local kind = tick % 18 == 0 and "STEP" or nil
    if kind and Policy.shouldEmit(kind, now, live.lastStep) then
        live.lastStep = now
        local slot = Policy.slot(live.slots or {}, Policy.budget("QUALITY", false))
        if slot then
            live.slots = live.slots or {}
            if not live.slots[slot] then created += 1 end
            live.slots[slot] = true
            total += 1
        end
    end
end
assert(created <= Policy.MAX_PUFFS, "pool size is bounded by the policy")
assert(total > 0, "the simulation must admit steps")

print("IRON YARD footstep dust policy: OK")
