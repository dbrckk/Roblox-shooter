local K = require("../src/shared/Contracts")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
local function unique(list)
    local seen, count = {}, 0
    for _, id in ipairs(list) do assert(not seen[id], "doublon " .. id); seen[id] = true; count += 1 end
    return count
end
for id, def in pairs(K.ById) do
    eq(K.get(id), def, "get")
    assert(K.metrics[def.metric] and def.target > 0 and def.reward > 0 and def.passXP > 0, "def " .. id)
    assert(type(def.label.en) == "string" and type(def.label.fr) == "string", "labels " .. id)
end
eq(K.get("nope"), nil, "inconnu")
eq(K.label("daily_kills", "FR"), "ÉLIMINATIONS", "label FR")
eq(K.label("daily_kills", "EN"), "ELIMINATIONS", "label EN")
eq(K.label("daily_kills", nil), "ELIMINATIONS", "label par défaut")
eq(K.label("nope", "FR"), nil, "label inconnu")
for id, def in pairs(K.ById) do
    assert(#def.label.en > 0 and #def.label.fr > 0, "libellé vide " .. id)
end
eq(unique(K.forDay(20000)), 3, "3 contrats du jour")
eq(unique(K.forWeek(3000)), 3, "3 contrats de semaine")
local variants = {}
for d = 20000, 20029 do
    local list = K.forDay(d)
    for _, id in ipairs(list) do eq(K.get(id).period, "daily", "période") end
    variants[table.concat(list, ",")] = true
end
local count = 0
for _ in pairs(variants) do count += 1 end
assert(count >= 3, "la rotation quotidienne doit varier")
eq(#K.forDay("x"), 0, "entrée invalide")
eq(K.day(86400 * 5 + 123), 5, "jour UTC"); eq(K.day(86400 * 5 + 123), K.day(86400 * 6 - 1), "jour UTC borne")
print("IRON YARD contracts: OK")
