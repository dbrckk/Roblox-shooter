local W = require("../src/shared/WeaponConfig")
local Plan = require("../src/shared/DuelSpawnPlan")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
eq(#W.All, 8, "huit armes jouables")
local seenIds, signatures = {}, {}
for _, id in ipairs(W.All) do
    assert(not seenIds[id], "arme dupliquée " .. tostring(id))
    seenIds[id] = true
    local def = W.get(id)
    assert(type(def) == "table", "définition manquante " .. id)
    assert(type(def.displayName) == "string" and #def.displayName > 0, "nom " .. id)
    assert(type(def.kind) == "string" and #def.kind > 0, "type " .. id)
    assert(type(def.damage) == "number" and def.damage > 0, "dégâts " .. id)
    assert(type(def.headshotDamage) == "number" and def.headshotDamage >= def.damage, "tête " .. id)
    assert(type(def.fireCooldown) == "number" and def.fireCooldown >= 0, "cadence " .. id)
    assert(type(def.range) == "number" and def.range > 0, "portée " .. id)
    local signature = table.concat({
        def.kind, tostring(def.automatic == true), tostring(def.magazineSize or 0),
        string.format("%.3f", def.fireCooldown), tostring(def.damage),
        tostring(def.headshotDamage), tostring(def.range),
    }, "|")
    assert(not signatures[signature], "armes identiques " .. id .. " et " .. tostring(signatures[signature]))
    signatures[signature] = id
end
local arenas = { Plan.YARD, Plan.SORTING, "FOUNDRY", "SKY", "DOCK" }
local labels, arenaSeen = {}, {}
for _, arena in ipairs(arenas) do
    assert(not arenaSeen[arena], "arène dupliquée " .. arena)
    arenaSeen[arena] = true
    if arena ~= Plan.YARD then assert(Plan.small(arena), "arène non planifiée " .. arena) end
    local label = Plan.arenaLabel(arena)
    assert(type(label) == "string" and #label > 0, "libellé d'arène " .. arena)
    assert(not labels[label], "libellé d'arène dupliqué " .. label)
    labels[label] = arena
end
assert(#arenas >= 4, "au moins quatre arènes")
local options = Plan.options(nil, "FFA", 1)
assert(type(options) == "table" and #options == 3, "rotations d'arènes")
local optionSeen = {}
for _, arena in ipairs(options) do
    assert(not optionSeen[arena], "option dupliquée")
    optionSeen[arena] = true
    assert(arenaSeen[arena], "option hors catalogue " .. arena)
end
print("IRON YARD content catalog: OK")
