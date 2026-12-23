local Cases = require("../src/shared/Cases")
local C = require("../src/shared/Cosmetics")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
for id, def in pairs(Cases.Defs) do
    eq(Cases.get(id), def, "get")
    assert(def.price > 0 and def.refund > 0 and def.refund < def.price, "prix/remboursement " .. id)
    assert(#def.items >= 4)
    for _, itemId in ipairs(def.items) do
        local item = C.get(itemId)
        assert(item and not C.isDefault(itemId) and item.price > 0, "pool " .. itemId)
    end
end
local first = Cases.pick("SalvageCrate", 0)
eq(first, Cases.Defs.SalvageCrate.items[1], "roll 0 = premier")
local last = Cases.pick("SalvageCrate", 0.999999)
eq(last, Cases.Defs.SalvageCrate.items[#Cases.Defs.SalvageCrate.items], "roll max = dernier")
local seen = {}
for i = 0, 199 do
    local picked = Cases.pick("FoundryCrate", (i + 0.5) / 200)
    assert(table.find(Cases.Defs.FoundryCrate.items, picked), "pick valide")
    seen[picked] = true
end
for _, itemId in ipairs(Cases.Defs.FoundryCrate.items) do assert(seen[itemId], "atteignable " .. itemId) end
eq(Cases.pick("SalvageCrate", -1), first, "roll négatif borné")
eq(Cases.pick("SalvageCrate", 5), last, "roll > 1 borné")
eq(Cases.pick("SalvageCrate", 0 / 0), nil, "NaN refusé")
eq(Cases.pick("Nope", 0.5), nil, "caisse inconnue")
print("IRON YARD cosmetic cases: OK")
