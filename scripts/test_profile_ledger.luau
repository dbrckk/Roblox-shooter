local L = require("../src/server/ProfileLedger")
local Shop = require("../src/shared/Shop")
local Cases = require("../src/shared/Cases")
local C = require("../src/shared/Cosmetics")
local K = require("../src/shared/Contracts")
local P = require("../src/shared/SeasonPass")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
local NOW = 20000 * 86400 + 3600
local base = L.new()
for _, slot in ipairs(C.Slots) do eq(base.equipped[slot], C.Defaults[slot], "défaut " .. slot) end
-- crédit + rejeu idempotent
local s1, r1 = L.apply(base, { kind = "Credit", amount = 5000, now = NOW, id = "op-credit-0001" })
assert(r1.ok); eq(s1.scrap, 5000)
local s1b, r1b = L.apply(s1, { kind = "Credit", amount = 5000, now = NOW, id = "op-credit-0001" })
assert(r1b.ok and r1b.duplicateOp); eq(s1b.scrap, 5000, "rejeu")
-- achat au prix du jour
local price = Shop.priceFor("Wrap_Hazard", NOW)
local s2, r2 = L.apply(s1, { kind = "Buy", itemId = "Wrap_Hazard", now = NOW, id = "op-buy-00001" })
assert(r2.ok); eq(s2.scrap, 5000 - price); assert(s2.owned.Wrap_Hazard)
local s2b, r2b = L.apply(s2, { kind = "Buy", itemId = "Wrap_Hazard", now = NOW })
assert(not r2b.ok and r2b.reason == "OWNED"); eq(s2b.scrap, s2.scrap)
local poor, r3 = L.apply(base, { kind = "Buy", itemId = "Wrap_Obsidian", now = NOW })
assert(not r3.ok and r3.reason == "SCRAP"); eq(poor.scrap, 0)
-- équipement
local s4, r4 = L.apply(s1, { kind = "Equip", slot = "Wrap", itemId = "Wrap_Hazard", now = NOW })
assert(not r4.ok and r4.reason == "LOCKED"); eq(s4.equipped.Wrap, "Wrap_Standard")
local s5, r5 = L.apply(s2, { kind = "Equip", slot = "Wrap", itemId = "Wrap_Hazard", now = NOW })
assert(r5.ok); eq(s5.equipped.Wrap, "Wrap_Hazard")
-- caisse : nouveau puis doublon remboursé
local rich = L.apply(s1, { kind = "Credit", amount = 5000, now = NOW, id = "op-credit-0002" })
local picked = Cases.pick("SalvageCrate", 0)
local c1, cr1 = L.apply(rich, { kind = "OpenCase", caseId = "SalvageCrate", roll = 0, now = NOW })
assert(cr1.ok and not cr1.duplicate); eq(cr1.itemId, picked); eq(c1.scrap, rich.scrap - 200, "prix caisse")
local c2, cr2 = L.apply(c1, { kind = "OpenCase", caseId = "SalvageCrate", roll = 0, now = NOW })
assert(cr2.ok and cr2.duplicate and cr2.refund == 60); eq(c2.scrap, c1.scrap - 200 + 60, "remboursement")
-- événements : contrats + XP de passe
local day, week = K.day(NOW), K.week(NOW)
local e1, er = L.apply(base, { kind = "Sync", now = NOW, credit = 500,
    events = { elimination = 60, headshot = 30, match = 10, victory = 10 }, id = "op-events-0001" })
assert(er.ok); eq(e1.missions.day, day); eq(e1.missions.week, week)
for _, id in ipairs(K.forDay(day)) do
    local def = K.get(id)
    local progress = e1.missions.daily[id] or 0
    assert(progress <= def.target, "progression bornée")
end
assert(e1.pass.xp > 0 and e1.pass.season == P.season(NOW))
-- réclamation d'un contrat terminé
local claimId
for _, id in ipairs(K.forDay(day)) do
    local def = K.get(id)
    if (e1.missions.daily[id] or 0) >= def.target then claimId = id break end
end
assert(claimId, "un contrat quotidien doit être terminé")
local c3, cr3 = L.apply(e1, { kind = "ClaimMission", period = "daily", missionId = claimId, now = NOW })
assert(cr3.ok); assert(c3.missions.claimedDaily[claimId]); eq(c3.scrap, e1.scrap + K.get(claimId).reward)
local c4, cr4 = L.apply(c3, { kind = "ClaimMission", period = "daily", missionId = claimId, now = NOW })
assert(not cr4.ok and cr4.reason == "OWNED"); eq(c4.scrap, c3.scrap)
-- paliers de passe
local lockedTier
for tier = 1, P.MAX_TIER do if tier > P.tierFor(e1.pass.xp) then lockedTier = tier break end end
if lockedTier then
    local _, lr = L.apply(e1, { kind = "ClaimPassTier", tier = lockedTier, now = NOW })
    assert(not lr.ok and lr.reason == "LOCKED")
end
local t1, tr1 = L.apply(e1, { kind = "ClaimPassTier", tier = 1, now = NOW })
assert(tr1.ok and t1.pass.claimed[1]); eq(t1.scrap, e1.scrap + P.reward(1).amount)
local t2, tr2 = L.apply(t1, { kind = "ClaimPassTier", tier = 1, now = NOW })
assert(not tr2.ok and tr2.reason == "OWNED"); eq(t2.scrap, t1.scrap)
local t5, tr5 = L.apply(e1, { kind = "ClaimPassTier", tier = 5, now = NOW })
assert(tr5.ok and t5.owned.Wrap_Hazard, "palier 5 débloque Wrap_Hazard")
-- saison suivante : remise à zéro du passe
local nextSeason = L.apply(e1, { kind = "Sync", now = NOW + P.SEASON_SECONDS, events = {} })
eq(nextSeason.pass.xp, 0, "reset saison"); eq(nextSeason.pass.season, P.season(NOW + P.SEASON_SECONDS))
-- normalisation
local n = L.normalize({ schema = 1, scrap = 120, owned = { Wrap_Hazard = true, Unknown = true, Wrap_Standard = true },
    equipped = { Wrap = "Wrap_Hazard", Charm = "Charm_Crown" }, recent = {} })
eq(n.scrap, 120); assert(n.owned.Wrap_Hazard and not n.owned.Unknown and not n.owned.Wrap_Standard)
eq(n.equipped.Wrap, "Wrap_Hazard"); eq(n.equipped.Charm, "Charm_None")
assert(not pcall(L.normalize, { schema = 99 }))
local _, invalid = L.apply(base, { kind = "Sync", now = NOW, events = { bad = 1 } })
assert(not invalid.ok and invalid.reason == "INVALID")
local _, creditTooBig = L.apply(base, { kind = "Sync", now = NOW, credit = 99999 })
assert(not creditTooBig.ok, "crédit par opération plafonné")
print("IRON YARD profile ledger: OK")
