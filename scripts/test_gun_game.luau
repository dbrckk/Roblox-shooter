local G = require("../src/shared/GunGame")
local W = require("../src/shared/WeaponConfig")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
eq(G.WIN_STAGE, 7); eq(#G.LADDER, 7)
local seen = {}
for _, id in ipairs(G.LADDER) do
    assert(W.isValid(id), "arme inconnue " .. id)
    assert(not seen[id], "arme dupliquée " .. id); seen[id] = true
end
eq(G.stageWeapon(1), "Pistol"); eq(G.stageWeapon(7), "Knife")
eq(G.stageWeapon(0), "Pistol"); eq(G.stageWeapon(99), "Knife"); eq(G.stageWeapon("x"), nil)
local state = G.newState()
local wrong, out = G.advance(state, "Sniper")
eq(wrong.stage, 1); assert(not out.advanced)
for step = 1, 7 do
    state, out = G.advance(state, G.LADDER[step])
    assert(out.advanced, "palier " .. step)
    if step < 7 then
        eq(state.stage, step + 1); eq(out.weaponId, G.LADDER[step + 1]); assert(not out.complete)
    else
        assert(out.complete and state.complete, "victoire au couteau")
    end
end
local _, after = G.advance(state, "Knife")
assert(not after.advanced, "plus rien après la victoire")
eq(G.label(1), "1/7"); eq(G.label(99), "7/7"); eq(G.label(nil), "1/7"); eq(G.label("2"), "2/7")
local _, bad = G.advance({}, "Pistol"); assert(not bad.advanced)
print("IRON YARD gun game rules: OK")
