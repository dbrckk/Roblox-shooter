local P = require("../src/shared/ContactShadowPolicy")
local function eq(a,e,n) assert(a==e,(n or "value")..": attendu "..tostring(e)..", reçu "..tostring(a)) end
eq(P.MAX_BLOBS, 8, "plafond global")
eq(P.budget("ECO", false), 0, "ECO")
eq(P.budget("BALANCED", false), 4, "desktop équilibré")
eq(P.budget("QUALITY", false), 6, "desktop qualité")
eq(P.budget("BALANCED", true), 2, "mobile équilibré")
eq(P.budget("QUALITY", true), 2, "mobile qualité")
eq(P.shouldUpdate(0, 0.5), false, "pas avant intervalle")
eq(P.shouldUpdate(0.11, 0), true, "intervalle écoulé")
eq(P.opacity("QUALITY", 0), 0.34, "opacité qualité")
eq(P.opacity("BALANCED", 3), 0.22, "opacité max")

-- Ordering: one squared distance per candidate, nearest first, no allocation.
local function entry(x, y, z) return { root = { Position = { X = x, Y = y, Z = z } } } end
local near, middle, far = entry(5, 0, 0), entry(12, 0, 0), entry(30, 0, 0)
local list = { far, near, middle }
eq(P.order(list, 0, 0, 0), 3, "nombre de candidats triés")
assert(list[1] == near and list[2] == middle and list[3] == far, "tri du plus proche au plus lointain")
eq(near.distance, 25, "distance au carré du plus proche")
eq(far.distance, 900, "distance au carré du plus lointain")
eq(near.order, 2, "ordre de découverte du proche")
eq(middle.order, 3, "ordre de découverte du moyen")
eq(far.order, 1, "ordre de découverte du lointain")

-- Elevated camera: vertical offset participates in the distance.
local high = { entry(0, 10, 0), entry(0, 0, 6) }
P.order(high, 0, 0, 0)
eq(high[1].root.Position.Z, 6, "le candidat au sol reste le plus proche")
eq(high[2].distance, 100, "hauteur prise en compte")

-- Equal distances keep their discovery order (no name lookup, no randomness).
local a, b, c = entry(10, 0, 0), entry(-10, 0, 0), entry(0, 10, 0)
local ties = { a, b, c }
eq(P.order(ties, 0, 0, 0), 3, "égalité prise en charge")
assert(ties[1] == a and ties[2] == b and ties[3] == c, "égalité: ordre de découverte conservé")

-- Missing or invalid positions sort last instead of breaking the refresh.
local broken = { entry(0 / 0, 0, 0), { root = nil }, entry(3, 0, 0) }
eq(P.order(broken, 0, 0, 0), 3, "positions invalides tolérées")
eq(broken[1].root.Position.X, 3, "position valide prioritaire")
eq(broken[3].distance, math.huge, "position invalide en dernier")

-- Invalid camera or entries: nothing is reordered.
local unsorted = { far, near }
eq(P.order(unsorted, 0 / 0, 0, 0), 2, "œil invalide: distance infinie")
eq(unsorted[1], far, "œil invalide: ordre conservé")
eq(unsorted[1].distance, math.huge, "œil invalide: distance infinie stockée")
eq(P.order({ near, "not an entry" }, 0, 0, 0), 0, "entrée non-table refusée")
eq(P.order({}, 0, 0, 0), 0, "liste vide")
eq(P.order(nil, 0, 0, 0), 0, "liste absente")
local single = { near }
eq(P.order(single, 0, 0, 0), 1, "candidat unique")
eq(single[1], near, "candidat unique conservé")

-- Large bounded refresh: always deterministic and sorted.
local many = {}
for i = 1, 24 do many[i] = entry((i % 5) * 3, 0, i) end
eq(P.order(many, 0, 0, 0), 24, "liste longue")
for i = 2, #many do
    assert(many[i - 1].distance <= many[i].distance, "liste longue triée")
    if many[i - 1].distance == many[i].distance then
        assert(many[i - 1].order < many[i].order, "égalités stables")
    end
end
print("IRON YARD contact shadow policy: OK")
