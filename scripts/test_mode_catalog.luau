local M = require("../src/shared/ModeCatalog")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
local seen = {}
for _, id in ipairs(M.Order) do
    assert(not seen[id], "doublon " .. id); seen[id] = true
    local def = M.get(id)
    assert(def and def.id == id, "définition " .. id)
    assert(def.teamSize >= 1 and def.winLimit >= 1 and type(def.objective) == "string")
    assert(type(def.label.en) == "string" and type(def.label.fr) == "string")
end
eq(M.label("FFA", "FR"), "MÊLÉE GÉNÉRALE"); eq(M.label("FFA", "EN"), "FREE-FOR-ALL")
eq(M.label("Nope", "FR"), nil); eq(M.get(42), nil)
assert(M.isPublic("FFA") and M.isPublic("GUN_GAME"))
assert(not M.isPublic("DUEL") and not M.isPublic("Nope") and not M.isPublic("RANKED"))
eq(#M.forKind("reserved"), 2, "deux formats réservés (1v1, 2v2)")
eq(#M.forKind("public"), 1); eq(#M.forKind("public_variant"), 1); eq(#M.forKind("ranked"), 1)
print("IRON YARD mode catalog: OK")
