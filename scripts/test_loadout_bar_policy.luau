-- IRON YARD / desktop arsenal strip regression (pure Luau).
local Policy = require("../src/shared/LoadoutBarPolicy")

local Kit = require("../src/shared/OperatorKit")
for i, expected in ipairs({"AR","VX-9","DR-12"}) do
    local player = {GetAttribute=function(_,key) if key=="KitSlot" then return i end end}
    assert(Policy.label(Kit.slot(player,"AssaultRifle"))==expected)
    assert(Policy.label(Kit.slot(player,"Pistol"))==(i==3 and "H-40" or "PISTOL"))
end
assert(Policy.MAX_SLOTS == 5)
assert(Policy.label("AssaultRifle") == "AR")
assert(Policy.label("Pistol") == "PISTOL")
assert(Policy.label("Shotgun") == "B-8")
assert(Policy.label("Sniper") == "SNIP")
assert(Policy.label("Knife") == "KNIFE")
for _, invalid in ipairs({ nil, "", 42, true, {}, "Unknown" }) do
    assert(Policy.label(invalid) == "SLOT", "Unknown ids use a neutral slot label")
end

local order = { "AssaultRifle", "Pistol", "Shotgun", "Sniper", "Knife" }
local slots = Policy.slots(order)
assert(#slots == 5)
assert(slots[1].key == "1" and slots[1].label == "AR" and slots[1].weaponId == "AssaultRifle")
assert(slots[4].key == "4" and slots[4].label == "SNIP")
assert(Policy.activeIndex(order, "Shotgun") == 3)
assert(Policy.activeIndex(order, "Unknown") == nil)
assert(Policy.activeIndex(nil, "Pistol") == nil)
assert(Policy.activeIndex(order, nil) == nil)

local short = Policy.slots({ "AssaultRifle", "Pistol" })
assert(#short == 2 and short[2].index == 2)

local invalid = Policy.slots({ "AssaultRifle", nil, 7, "Knife" })
assert(#invalid == 2, "Missing or non-string ids are skipped")
assert(invalid[2].weaponId == "Knife" and invalid[2].key == "4",
    "The real slot key is preserved after skipped entries")

local oversized = Policy.slots({ "A", "B", "C", "D", "E", "F", "G" })
assert(#oversized == Policy.MAX_SLOTS, "Only five slots exist")

assert(#Policy.slots(nil) == 0 and #Policy.slots("nope") == 0)

assert(Instance == nil and game == nil, "LoadoutBarPolicy must stay pure")
print("IRON YARD loadout bar policy: labels, order, active slot and hostile data OK")
