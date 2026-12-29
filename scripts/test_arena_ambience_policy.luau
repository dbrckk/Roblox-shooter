local P = require("../src/shared/ArenaAmbiencePolicy")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end

-- Per-arena identity: five distinct, bounded profiles; invalid falls back to YARD.
local arenas = { "YARD", "SORTING", "FOUNDRY", "SKY", "DOCK" }
local seen = {}
for _, arena in ipairs(arenas) do
    local p = P.profile(arena)
    assert(type(p) == "table", arena)
    assert(p.kind == "DUST" or p.kind == "EMBER" or p.kind == "MIST", arena .. " kind")
    for _, channel in ipairs({ "red", "green", "blue" }) do
        assert(p[channel] % 1 == 0 and p[channel] >= 0 and p[channel] <= 255, arena .. " " .. channel)
    end
    assert(p.size >= 0.05 and p.size <= 0.5, arena .. " size")
    assert(p.opacity > 0 and p.opacity <= 0.75, arena .. " opacity")
    assert(p.rise >= -0.5 and p.rise <= 1.5, arena .. " rise")
    assert(p.drift >= 0.1 and p.drift <= 1.5, arena .. " drift")
    assert(p.life >= 1 and p.life <= 5, arena .. " life")
    local key = string.format("%s|%d|%d|%d|%.2f", p.kind, p.red, p.green, p.blue, p.size)
    assert(not seen[key], "arena ambience profiles must be distinct: " .. arena)
    seen[key] = arena
end
eq(P.profile(nil), P.profile("YARD"), "nil arena falls back to YARD")
eq(P.profile("UNKNOWN"), P.profile("YARD"), "unknown arena falls back to YARD")
eq(P.profile(12), P.profile("YARD"), "invalid arena falls back to YARD")
eq(P.profile("FOUNDRY").kind, "EMBER", "foundry rises with embers")
eq(P.profile("DOCK").kind, "MIST", "dock mist")

-- Budgets: ECO is empty, every cap stays inside the fixed pool, quality grows.
eq(P.MAX_PARTS, 10, "pool cap")
eq(P.budget("ECO", false), 0, "ECO desktop")
eq(P.budget("ECO", true), 0, "ECO mobile")
assert(P.budget("BALANCED", false) > 0 and P.budget("QUALITY", false) >= P.budget("BALANCED", false), "desktop quality")
assert(P.budget("BALANCED", true) > 0 and P.budget("QUALITY", true) >= P.budget("BALANCED", true), "mobile quality")
assert(P.budget("QUALITY", true) < P.budget("QUALITY", false), "mobile costs less than desktop")
assert(P.budget("BALANCED", true) < P.budget("BALANCED", false), "mobile balanced costs less")
for _, preset in ipairs({ "ECO", "BALANCED", "QUALITY", "UNKNOWN" }) do
    for _, isTouch in ipairs({ false, true }) do
        local cap = P.budget(preset, isTouch)
        assert(cap % 1 == 0 and cap >= 0 and cap <= P.MAX_PARTS, preset .. " cap")
        local interval = P.interval(preset, isTouch)
        if cap == 0 then
            eq(interval, 0, preset .. " interval without budget")
        else
            assert(interval >= 0.2 and interval <= 1.5, preset .. " interval")
        end
    end
end

-- Pool: bounded reuse, no cut-off of a still-visible mote, expiry recycling.
local slots = {}
local first, index = P.claim(slots, 10, 2)
assert(first and index == 1, "first claim")
first.startedAt, first.expiresAt = 10, 11
local second, secondIndex = P.claim(slots, 10.2, 2)
assert(second and secondIndex == 2, "second claim")
second.startedAt, second.expiresAt = 10.2, 11.2
eq(P.claim(slots, 10.3, 2), nil, "saturated pool skips emission")
eq(#slots, 2, "pool never exceeds the cap")
local reused, reusedIndex = P.claim(slots, 11.05, 2)
assert(reused == first and reusedIndex == 1, "expired slot is recycled first")
eq(P.claim(slots, 10.4, 0), nil, "no claim without budget")
eq(P.claim(slots, 10.4, 11), nil, "cap above the fixed maximum")
eq(P.claim(slots, 10.0, 1.5), nil, "non-integer cap")
eq(P.claim(slots, -1, 2), nil, "negative clock")
eq(P.claim(slots, 0 / 0, 2), nil, "NaN clock")
eq(P.claim(slots, 10.5, 2), nil, "clock never moves backwards")

-- Sampling: linear progress, out-of-budget or expired slots are released.
local slot = { startedAt = 20, expiresAt = 24 }
eq(P.sample(slot, 20, true), 0, "spawn progress")
eq(P.sample(slot, 22, true), 0.5, "mid-life progress")
eq(P.sample(slot, 23.9, true) > 0.97, true, "end progress")
eq(P.sample(slot, 24, true), nil, "expired")
eq(P.sample(slot, 22, false), nil, "over budget")
eq(P.sample(slot, 22, nil), nil, "visibility must be true")
eq(P.sample(nil, 22, true), nil, "missing slot")
eq(P.sample({ startedAt = 4, expiresAt = 4 }, 4, true), nil, "zero-length life")

-- Fade: transparent at both ends, full in the middle, invalid input is safe.
eq(P.fade(0), 0, "fade start")
eq(P.fade(0.15), 1, "fade settled")
eq(P.fade(0.5), 1, "fade middle")
assert(math.abs(P.fade(0.8) - 0.5) < 1e-9, "fade out")
eq(P.fade(1), 0, "fade end")
eq(P.fade(-1), 0, "fade below range")
eq(P.fade(2), 0, "fade above range")
eq(P.fade(0 / 0), 0, "fade NaN")

-- Deterministic offsets stay inside a bounded ring around the camera.
local previous = nil
for i = 1, 400 do
    local x, y, z = P.spawnOffset(i)
    local radius = math.sqrt(x * x + z * z)
    assert(radius >= 6.99 and radius <= 20.01, "offset radius " .. i)
    assert(y >= -2.51 and y <= 5.51, "offset height " .. i)
    local dx, dz = P.driftDirection(i)
    assert(math.abs(math.sqrt(dx * dx + dz * dz) - 1) < 1e-9, "unit drift " .. i)
    local signature = string.format("%.4f|%.4f|%.4f", x, y, z)
    assert(signature ~= previous, "consecutive offsets differ")
    previous = signature
end
local radX, radY, radZ = P.spawnOffset(7)
local sameX, sameY, sameZ = P.spawnOffset(7)
eq(radX, sameX, "offset deterministic x")
eq(radY, sameY, "offset deterministic y")
eq(radZ, sameZ, "offset deterministic z")
local bx, by, bz = P.spawnOffset(nil)
local fx, fy, fz = P.spawnOffset(1)
eq(bx, fx, "invalid index falls back to one")
eq(by, fy, "invalid index falls back to one y")
eq(bz, fz, "invalid index falls back to one z")

-- Retiring releases every live slot immediately for the next arena.
local pool = {}
local liveA = P.claim(pool, 1, 4)
liveA.startedAt, liveA.expiresAt = 1, 3
local liveB = P.claim(pool, 2, 4)
liveB.startedAt, liveB.expiresAt = 2, 4
eq(P.retireAll(pool), 2, "retired live motes")
eq(P.sample(liveA, 2, true), nil, "retired mote is hidden at once")
local again, againIndex = P.claim(pool, 2, 4)
assert(again == liveA and againIndex == 1, "retired slot is immediately reusable")
eq(P.retireAll(nil), 0, "retire tolerates invalid input")

print("IRON YARD arena ambience policy: OK")
