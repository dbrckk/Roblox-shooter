local S = require("../src/shared/Shop")
local C = require("../src/shared/Cosmetics")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end
local DAY = 20000 * 86400
local a, b = S.offers(DAY), S.offers(DAY + 3600)
eq(#a, 4, "quatre offres")
local seen, offerIds = {}, {}
for slot, offer in ipairs(a) do
    local item = C.get(offer.itemId)
    assert(item and item.price > 0, "offre achetable")
    assert(not seen[offer.itemId], "offre unique"); seen[offer.itemId] = true; offerIds[offer.itemId] = true
    eq(offer.basePrice, item.price, "prix de base")
    assert(offer.price >= 1 and offer.price <= item.price, "prix borné")
    if slot == 1 then assert(offer.price < item.price, "première offre remisée") end
    eq(S.priceFor(offer.itemId, DAY), offer.price, "prix du jour")
    eq(b[slot].itemId, offer.itemId, "déterministe dans la journée")
end
local nextDay = S.offers(DAY + 86400)
assert(nextDay[1].itemId ~= a[1].itemId or nextDay[2].itemId ~= a[2].itemId, "rotation quotidienne")
local outside
for _, item in ipairs(C.Items) do
    if item.price > 0 and not offerIds[item.id] then outside = item break end
end
assert(outside, "il faut un article hors offre")
eq(S.priceFor(outside.id, DAY), outside.price, "hors offre prix plein")
eq(S.priceFor("Wrap_Standard", DAY), nil, "défaut non achetable")
eq(S.priceFor("Nope", DAY), nil, "inconnu")
eq(S.priceFor(outside.id, "x"), nil, "date invalide")
print("IRON YARD daily shop: OK")
