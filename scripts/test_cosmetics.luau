local C = require("../src/shared/Cosmetics")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
assert(#C.Slots == 3 and C.Slots[1] == "Wrap")
for _, slot in ipairs(C.Slots) do
    local list = C.forSlot(slot)
    assert(#list >= 4, "slot trop petit " .. slot)
    for _, item in ipairs(list) do
        eq(item.slot, slot, "slot")
        assert(type(item.name) == "string" and #item.name > 0)
        assert(C.Rarity[item.rarity] ~= nil, "rareté inconnue " .. tostring(item.rarity))
        assert(type(item.price) == "number" and item.price >= 0 and item.price % 1 == 0)
        eq(C.isDefault(item.id), item.price == 0, "default")
    end
    assert(C.isDefault(C.Defaults[slot]), "default gratuit " .. slot)
end
local hazard = C.get("Wrap_Hazard")
assert(hazard and #hazard.colors == 3)
for _, rgb in ipairs(hazard.colors) do
    assert(#rgb == 3)
    for _, v in ipairs(rgb) do assert(v >= 0 and v <= 255 and v % 1 == 0) assert(v == v) end
end
eq(C.get("Nope"), nil, "get inconnu")
eq(C.get(12), nil, "get non-string")
local hazardSwatch = C.swatch("Wrap_Hazard")
assert(hazardSwatch and #hazardSwatch == 3, "nuancier wrap")
assert(hazardSwatch[1][1] == 214 and hazardSwatch[3][3] == 93, "couleurs wrap")
local crownSwatch = C.swatch("Charm_Crown")
assert(crownSwatch and #crownSwatch == 1 and crownSwatch[1][1] == 255, "nuancier charme")
eq(C.swatch("Nope"), nil, "nuancier inconnu")
local state = { owned = { Wrap_Hazard = true }, equipped = { Wrap = "Wrap_Hazard", Charm = "Charm_Crown" } }
assert(C.owned(state, "Wrap_Hazard") and C.owned(state, "Wrap_Standard") and not C.owned(state, "Wrap_Arctic"))
eq(C.equipped(state, "Wrap").id, "Wrap_Hazard", "équipé")
eq(C.equipped(state, "Charm").id, "Charm_None", "verrouillé retombe sur défaut")
eq(C.equipped({}, "Wrap").id, "Wrap_Standard", "état vide")
eq(C.encodeOwned(state.owned), "Wrap_Hazard", "encodage")
eq(C.encodeOwned({ Wrap_Hazard = true, Wrap_Standard = true, Bad = true }), "Wrap_Hazard", "filtre")
print("IRON YARD cosmetics catalog: OK")
