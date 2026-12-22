-- IRON YARD / duel versus intro regression (pure Luau).
local Policy = require("../src/shared/DuelIntroPolicy")

assert(Policy.DURATION > 1 and Policy.DURATION < 3)
assert(Policy.cleanName("  Rook  ", "X") == "Rook")
assert(Policy.cleanName("A\n\tB", "X") == "A B")
assert(Policy.cleanName("", "FALLBACK") == "FALLBACK")
assert(Policy.cleanName(nil, "FALLBACK") == "FALLBACK")
assert(#Policy.cleanName(string.rep("A", 40), "X") == Policy.MAX_NAME)

assert(Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 1, 2))
assert(Policy.shouldShow("DUEL_PREP", "DUEL", false, false, -1, -2),
    "Studio local test users still get the intro")
assert(not Policy.shouldShow("LIVE", "DUEL", false, false, 1, 2), "Only preparation")
assert(not Policy.shouldShow("DUEL_PREP", "FFA", false, false, 1, 2), "Only duels")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", true, false, 1, 2), "Practice hides it")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, true, 1, 2), "Menus hide it")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 1, 1), "Same player rejected")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, false, nil, 2), "Missing A rejected")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 0 / 0, 2), "NaN id rejected")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 1.5, 2), "Fractional id rejected")
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 0, 2), "Zero id rejected")

assert(Policy.teamLabel("Rook", nil) == "Rook")
assert(Policy.teamLabel("Rook", "Vale") == "Rook + Vale")
assert(Policy.teamLabel("Rook", "Rook") == "Rook")
assert(Policy.teamLabel(" ", nil) == "OPERATOR")

assert(Policy.scoreLabel(2, 1) == "2  :  1")
assert(Policy.scoreLabel(2.9, -4) == "2  :  0")
assert(Policy.scoreLabel(0 / 0, 1 / 0) == "0  :  0")

assert(Policy.matchPoint(4, 2, 5), "A side one round from the limit is match point")
assert(Policy.matchPoint(2, 4, 5))
assert(not Policy.matchPoint(3, 2, 5))
assert(not Policy.matchPoint(5, 5, 5), "A completed score is not a warning")
assert(Policy.matchPoint(14, 3, 15))

assert(Policy.subtitle(2, 3, 5) == "1V1  /  BOUT 3  /  FIRST TO 5")
assert(Policy.subtitle(4, 0, 5) == "2V2  /  BOUT 0  /  FIRST TO 5")
assert(Policy.subtitle(nil, 0 / 0, nil) == "1V1  /  BOUT 0  /  FIRST TO 5")

assert(Instance == nil and game == nil, "DuelIntroPolicy must stay pure")
print("IRON YARD duel intro policy: gating, names, score and match point OK")

assert(Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 1, 2, 0))
assert(not Policy.shouldShow("DUEL_PREP", "DUEL", false, false, 1, 2, 1))
