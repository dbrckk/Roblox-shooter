-- IRON YARD / combat medal label regression (pure Luau).
local Policy = require("../src/shared/CombatMedalPolicy")

assert(Policy.medal(1, 1, false, false) == "ELIMINATION")
assert(Policy.medal(1, 1, true, false) == "HEADSHOT")
assert(Policy.medal(2, 2, false, false) == "DOUBLE KILL")
assert(Policy.medal(3, 3, true, false) == "TRIPLE KILL")
assert(Policy.medal(4, 4, false, false) == "MULTI-KILL")
assert(Policy.medal(9, 4, false, false) == "MULTI-KILL")

assert(Policy.medal(1, 3, false, false) == "ON A ROLL")
assert(Policy.medal(1, 5, false, false) == "RAMPAGE")
assert(Policy.medal(1, 7, false, false) == "DOMINATING")
assert(Policy.medal(1, 10, false, false) == "UNSTOPPABLE")
assert(Policy.medal(1, 12, false, false) == "UNSTOPPABLE")
assert(Policy.medal(1, 4, false, false) == "ON A ROLL",
    "The streak label holds until the next tier")

assert(Policy.medal(1, 1, true, true) == "FIRST BLOOD",
    "The first elimination of the round outranks the headshot label")
assert(Policy.medal(3, 3, false, true) == "FIRST BLOOD",
    "A first-blood flag is explicit, not inferred from the chain")
assert(Policy.medal(3, 3, true, false) == "TRIPLE KILL",
    "A headshot during a chain keeps the chain label")

-- Hostile or missing numbers never produce a fake medal.
for _, invalid in ipairs({ nil, "", 0 / 0, 1 / 0, -1 / 0, true, {} }) do
    assert(Policy.medal(invalid, invalid, false, false) == "ELIMINATION")
end
assert(Policy.medal(0 / 0, 10, false, false) == "UNSTOPPABLE",
    "One corrupt counter must not erase the other")
assert(Policy.medal(2.9, 2.9, false, false) == "DOUBLE KILL")
assert(Policy.medal(-4, -9, false, false) == "ELIMINATION")

assert(Instance == nil and game == nil, "CombatMedalPolicy must stay pure")
print("IRON YARD combat medals: first blood, chains, streaks and hostile data OK")
