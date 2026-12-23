local HudFit = require("../src/shared/HudFit")
local function ok(cond, message) assert(cond, message) end
local function eq(a, e, n) assert(math.abs(a - e) < 0.001, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end

for _, width in ipairs({ 320, 360, 414, 568, 844, 1280, 1920 }) do
    local scale = HudFit.scorePanel(width)
    ok(scale >= 0.6 and scale <= 1, "échelle du panneau de score hors bornes à " .. width)
    ok(340 * scale <= width - 12, "panneau de score trop large à " .. width)
    ok(16 * scale >= 9.5, "titre du score trop petit à " .. width)
    ok(12 * scale >= 7, "détail du score trop petit à " .. width)
end
eq(HudFit.scorePanel(1280), 1, "PC 1080p panneau")
eq(HudFit.scorePanel(360), 0.694, "téléphone étroit panneau")

local viewports = {
    { 360, 780 }, { 780, 360 }, { 844, 390 }, { 1280, 720 }, { 1920, 1080 },
}
for _, vp in ipairs(viewports) do
    local x, y = vp[1], vp[2]
    local results = HudFit.results(x, y)
    ok(results >= 0.54 and results <= 1, "échelle résultats hors bornes")
    ok(434 * results <= x, "résultats trop larges pour " .. x .. "x" .. y)
    ok(392 * results <= y, "résultats trop hauts pour " .. x .. "x" .. y)
    local podium = HudFit.podium(x, y)
    ok(podium >= 0.5 and podium <= 1, "échelle podium hors bornes")
    ok(700 * podium <= x, "podium trop large pour " .. x .. "x" .. y)
    ok(430 * podium <= y, "podium trop haut pour " .. x .. "x" .. y)
end
eq(HudFit.results(1920, 1080), 1, "PC résultats")
eq(HudFit.results(844, 390), 390 / 416, "Galaxy A52 résultats")
eq(HudFit.podium(844, 390), 390 / 470, "Galaxy A52 podium")
print("IRON YARD HUD layout fit: OK")
