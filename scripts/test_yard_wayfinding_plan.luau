local Plan = require("../src/shared/YardWayfindingPlan")
local zones = Plan.zones()
assert(#zones == 4, "Four clear lane names, no redundant signage")
local seen = {}
for i, zone in ipairs(zones) do
    assert(zone.id == string.format("%02d", i), "Stable field signage IDs")
    assert(type(zone.label) == "string" and #zone.label <= 18,
        "Large painted names must stay legible at phone resolution")
    assert(math.abs(zone.x) == 52 and math.abs(zone.z) == 112,
        "Marks remain in wide open freight lanes away from warehouse")
    assert(math.abs(zone.x) + 12 < 88,
        "Marks never overlap x=100 container collider footprints")
    assert(math.abs(zone.z) + 3.5 < 174,
        "Marks stay within the main 356x356 playable floor")
    local key = tostring(zone.x) .. ":" .. tostring(zone.z)
    assert(not seen[key], "Distinct non-overlapping zones")
    seen[key] = true
    for _, forklift in ipairs({
        { x = -72, z = -115 }, { x = 72, z = 115 },
    }) do
        assert(math.abs(zone.x - forklift.x) > 16
            or math.abs(zone.z - forklift.z) > 10,
            "Floor identity marks should not hide under a forklift")
    end
end
print("IRON YARD four high-contrast and nonblocking yard sector labels: OK")

local Deck = require("../src/shared/LoadingDeckPlan")
local ramp, underpass, yardExit = table.unpack(Plan.transferRoutes())
assert(ramp.id == "RAMP" and underpass.id == "UNDERPASS")
assert(ramp.z == underpass.z and ramp.x == Deck.ramp().x and underpass.x < -14.1,
    "Read both choices on the same approach, west of the container or in line with the ramp")
local previousZ = ramp.z
for _, arrow in ipairs(ramp.arrows) do
    assert(arrow.x == ramp.x and arrow.z < previousZ and arrow.yaw == 0,
        "Ramp arrows stay on the uphill centerline")
    previousZ = arrow.z
end
local turn = underpass.arrows[4]
assert(turn.z < 90 - 0.25 and turn.yaw == -math.pi / 2,
    "Turn east only beyond the center container")
local entry = underpass.arrows[#underpass.arrows - 1]
assert(entry.x > Deck.support(-1).x + Deck.support(-1).width / 2 + 2.1
    and entry.x < Deck.ramp().x - Deck.ramp().width / 2 - 2.1,
    "Point down the clear valley between the ramp and the west support")
assert(entry.z == turn.z and entry.yaw == 0
    and underpass.arrows[#underpass.arrows].z == Deck.z)
print("IRON YARD separated ramp and underpass directions: OK")

assert(yardExit.id == "YARD_EXIT" and yardExit.label == "YARD EXIT")
assert(yardExit.x == entry.x and yardExit.z + 1.9 < Deck.z - Deck.depth / 2,
    "The exit label is visible from the passage and is outside the deck shadow line")
local eastEdge = Deck.x + Deck.width / 2
local rampEdge = Deck.ramp().x + Deck.ramp().width / 2
local lastX, lastZ = yardExit.x, yardExit.z
for i, arrow in ipairs(yardExit.arrows) do
    if i <= 2 then
        assert(arrow.x > lastX and arrow.z == lastZ and arrow.yaw == -math.pi / 2,
            "Clear the deck to the east after leaving the passage")
    else
        assert(arrow.x > math.max(eastEdge, rampEdge) + 2.1 and arrow.yaw == math.pi,
            "The path returns to the yard on the far side of the ramp")
        assert(i == 3 and arrow.z == lastZ or i > 3 and arrow.z > lastZ)
    end
    lastX, lastZ = arrow.x, arrow.z
end
assert(lastZ > ramp.arrows[#ramp.arrows].z - 0.001, "The return signs lead out into the yard")
print("IRON YARD underpass exit and clear return lane: OK")

-- Three static panels, bolted to the existing deck. They are read at speed on
-- the matching approach, stay out of the ramp and passage envelopes, and use
-- a bounded SurfaceGui draw distance with AlwaysOnTop disabled in the art.
local signs = Plan.transferSigns()
local routes = Plan.transferRoutes()
assert(#signs == 3, "Exactly three transfer-deck wayfinding panels")
local deckBottom = Deck.top - Deck.height
local deckSouth = Deck.z + Deck.depth / 2
local deckNorth = Deck.z - Deck.depth / 2
local deckWest = Deck.x - Deck.width / 2
for index, sign in ipairs(signs) do
    assert(sign.id == routes[index].id and sign.label == routes[index].label,
        "Each panel names an already painted floor route")
    assert(sign.maxDistance >= 48 and sign.maxDistance <= 76,
        "Bounded draw distance, never a map-wide overlay")
    assert(sign.width >= 2.2 and sign.height >= 0.4 and sign.width / sign.height >= 3,
        "Wide, low-aspect sign faces stay legible while running")
    assert(sign.y - sign.height / 2 >= 5.0 and sign.y + sign.height / 2 < Deck.top,
        "Panels sit above standing eye height and below the deck top")
    assert(math.abs(sign.x) < 174 and math.abs(sign.z) < 174,
        "Panels stay inside the playable floor bounds")
end

local rampSign, underpassSign, exitSign = table.unpack(signs)
assert(rampSign.yaw == math.pi and underpassSign.yaw == math.pi / 2
    and exitSign.yaw == math.pi, "South, west and south-facing panels")
local function frontNormal(yaw)
    return -math.sin(yaw), -math.cos(yaw)
end
local nx, nz = frontNormal(rampSign.yaw)
assert(math.abs(nx) < 0.001 and math.abs(nz - 1) < 0.001,
    "Ramp panel faces the uphill approach")
nx, nz = frontNormal(underpassSign.yaw)
assert(math.abs(nx + 1) < 0.001 and math.abs(nz) < 0.001,
    "Underpass panel faces the eastbound turn")
nx, nz = frontNormal(exitSign.yaw)
assert(math.abs(nx) < 0.001 and math.abs(nz - 1) < 0.001,
    "Exit plate faces back into the underpass")

local rampWidthEdge = Deck.ramp().x - Deck.ramp().width / 2
assert(rampSign.width >= 4 and rampSign.height >= 0.9,
    "Ramp panel has a full-height reading band above the stencil")
assert(rampSign.x + rampSign.width / 2 <= rampWidthEdge - 0.04,
    "Ramp panel stays left of the ramp and outside its visible sweep")
assert(rampSign.z > deckSouth and rampSign.z - deckSouth < 0.3,
    "Ramp panel is bolted just proud of the south fascia")
assert(rampSign.y - rampSign.height / 2 > 7.44,
    "Ramp panel clears the existing 06 / TRANSFER stencil")
assert(rampSign.x - rampSign.width / 2 > deckWest
    and rampSign.x + rampSign.width / 2 < Deck.x + Deck.width / 2,
    "Ramp panel stays inside the deck silhouette")

assert(underpassSign.x < deckWest and deckWest - underpassSign.x < 0.2,
    "Underpass panel is flush on the west deck face")
assert(underpassSign.y - underpassSign.height / 2 > deckBottom,
    "Underpass panel hangs above the passage headroom")
assert(underpassSign.z - underpassSign.width / 2 <= underpass.arrows[4].z
    and underpassSign.z + underpassSign.width / 2 >= underpass.arrows[4].z,
    "Underpass panel covers the westward approach at the turn")
assert(underpassSign.z - underpassSign.width / 2 > deckNorth
    and underpassSign.z + underpassSign.width / 2 < deckSouth - 0.05,
    "Underpass panel stays on the west face")

assert(math.abs(exitSign.x - yardExit.x) > 1.2,
    "Exit plate sits beside the x = 9.6 exit line, not across it")
assert(exitSign.z > deckNorth and exitSign.z < deckNorth + 2,
    "Exit plate hangs under the north deck edge")
assert(math.abs(exitSign.y + exitSign.height / 2 - deckBottom) < 0.001,
    "Exit plate contacts the deck underside")
assert(exitSign.y - exitSign.height / 2 > 5.0,
    "Exit plate stays above eye level")
print("IRON YARD three anchored transfer-deck wayfinding panels: OK")
