local P = require("../src/shared/EnvironmentProfile")
local eco = P.get("ECO", true)
assert(eco.lamps == 0 and eco.bloom == false, "Eco disables dynamic lamps and bloom")
assert(eco.density < 0.1 and eco.exposure > 0, "Eco must preserve readable gameplay contrast")
local mobile = P.get("BALANCED", true)
local desktop = P.get("BALANCED", false)
local mq = P.get("QUALITY", true)
local dq = P.get("QUALITY", false)
assert(mobile.lamps == 2 and desktop.lamps == 4, "Mobile balanced light budget")
assert(mq.lamps == 4 and not mq.bloom, "Quality mobile avoids blooming white UI")
assert(dq.lamps == 8 and dq.bloom, "Quality PC can add restrained sun glints")
assert(dq.density <= 0.15 and dq.haze < 0.6, "Visual atmosphere cannot obscure combat")
local indices = P.activeFixtureIndices({70, 20, 120, 15, 400}, "BALANCED", true)
assert(indices[2] and indices[4] and not indices[1], "Nearest two lights win on mobile")
assert(not indices[3] and not indices[5], "Distance and count limits applied")
local ties = P.activeFixtureIndices({10, 10, 10}, "BALANCED", true)
assert(ties[1] and ties[2] and not ties[3], "Tie selection deterministic")
local nils = P.activeFixtureIndices({20, 30}, "ECO", false)
assert(next(nils) == nil, "No lamps active on Eco")
local invalid = P.activeFixtureIndices({0/0, -1, 20}, "QUALITY", false)
assert(invalid[3] and not invalid[1] and not invalid[2], "Reject malformed distances")
local smokeEco = P.get("ECO", true)
assert(smokeEco.exhausts == 0, "ECO emits no rooftop vapor")
assert(P.get("BALANCED", true).exhausts == 1, "Mobile balanced has one source")
assert(P.get("QUALITY", true).exhausts == 2, "High mobile has two sources")
assert(P.get("QUALITY", false).exhausts == 4, "High desktop has four sources")
assert(P.get("QUALITY", false).exhaustInterval >= 0.65,
    "Source emission is rate-capped on desktop")
local nearestVents = P.activeExhaustIndices({110, 32, 50, 60}, "BALANCED", true)
assert(nearestVents[2] and not nearestVents[1] and not nearestVents[3],
    "Balanced mobile selects only the closest rooftop exhaust")
local highVents = P.activeExhaustIndices({32, 90, 150, 60}, "QUALITY", true)
assert(highVents[1] and highVents[4] and not highVents[2] and not highVents[3],
    "High mobile only selects two in-range exhausts")
local ecoVents = P.activeExhaustIndices({5, 3}, "ECO", false)
assert(next(ecoVents) == nil, "ECO must allocate zero vapor geometry")
local malformedVents = P.activeExhaustIndices({0/0, math.huge, -4, 40}, "QUALITY", false)
assert(malformedVents[4] and not malformedVents[1]
    and not malformedVents[2] and not malformedVents[3],
    "Nonfinite and negative vent distances are rejected")
local warehouse = P.fixtureStyle("WAREHOUSE", "QUALITY", false)
local catwalk = P.fixtureStyle("CATWALK", "QUALITY", false)
local sorting = P.fixtureStyle("SORTING_BAY", "BALANCED", true)
assert(sorting and sorting.brightness <= catwalk.brightness
    and math.abs(sorting.red - sorting.blue) <= 12,
    "Sorting Bay uses neutral, restrained task lighting")
assert(P.fixtureStyle("SORTING_BAY", "ECO", true) == nil)
assert(warehouse.red > warehouse.blue and catwalk.blue > catwalk.red,
    "Warm warehouse lights differ from cool catwalk fixtures")
assert(warehouse.brightness <= 0.85 and catwalk.brightness <= 0.85,
    "Lighting strength must not wash out opponents")
assert(warehouse.range <= 32 and catwalk.range <= 32,
    "Fixture radius must not illuminate the whole warehouse")
local mobileWarm = P.fixtureStyle("WAREHOUSE", "BALANCED", true)
assert(mobileWarm.range < warehouse.range
    and mobileWarm.brightness < warehouse.brightness,
    "Mobile illumination is more limited than desktop")
assert(P.fixtureStyle("WAREHOUSE", "ECO", true) == nil,
    "ECO must never allocate dynamic fixture light")
assert(P.fixtureStyle("CATWALK", "ECO", false) == nil,
    "ECO desktop must also avoid dynamic fixture light")
print("IRON YARD bright industrial atmosphere, colored task lights and exhaust: OK")
