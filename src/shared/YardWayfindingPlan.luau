-- IRON YARD / permanent non-gameplay sector names on the asphalt.
-- The signs are original, high-contrast wayfinding, not spawn objectives.
local LoadingDeck = require(script and script.Parent.LoadingDeckPlan or "./LoadingDeckPlan")
local Plan = {}

function Plan.zones()
    return {
        { id = "01", x = -52, z = -112, label = "WEST / SOUTH" },
        { id = "02", x = 52, z = -112, label = "EAST / SOUTH" },
        { id = "03", x = -52, z = 112, label = "WEST / NORTH" },
        { id = "04", x = 52, z = 112, label = "EAST / NORTH" },
    }
end

function Plan.transferRoutes()
    local ramp = LoadingDeck.ramp()
    local rampFootZ = ramp.z + math.sin(ramp.pitch) * ramp.height / 2
        + math.cos(ramp.pitch) * ramp.length / 2
    local turnZ = LoadingDeck.z + LoadingDeck.depth / 2 - 1.5
    local westLane = -16.5
    local underpassX = LoadingDeck.x - 3.4
    local exitZ = LoadingDeck.z - LoadingDeck.depth / 2 - 3
    local returnLane = LoadingDeck.x + LoadingDeck.width / 2 + 4.5
    return {
        {
            id = "RAMP",
            label = "RAMP / UP",
            x = ramp.x,
            z = rampFootZ + 8,
            arrows = {
                { x = ramp.x, z = rampFootZ + 5, yaw = 0 },
                { x = ramp.x, z = rampFootZ + 2.4, yaw = 0 },
            },
        },
        {
            id = "UNDERPASS",
            label = "UNDERPASS",
            x = westLane,
            z = rampFootZ + 8,
            arrows = {
                { x = westLane, z = 119, yaw = 0 },
                { x = westLane, z = 107, yaw = 0 },
                { x = westLane, z = 96, yaw = 0 },
                -- Go around the container before turning below the deck.
                { x = westLane, z = turnZ, yaw = -math.pi / 2 },
                { x = -6, z = turnZ, yaw = -math.pi / 2 },
                { x = 3.5, z = turnZ, yaw = -math.pi / 2 },
                { x = underpassX, z = turnZ, yaw = 0 },
                { x = underpassX, z = LoadingDeck.z, yaw = 0 },
            },
        },
        {
            id = "YARD_EXIT",
            label = "YARD EXIT",
            x = underpassX,
            z = exitZ,
            arrows = {
                { x = underpassX + 6, z = exitZ, yaw = -math.pi / 2 },
                { x = returnLane - 3.5, z = exitZ, yaw = -math.pi / 2 },
                -- Turn south after clearing the edge of the deck and ramp.
                { x = returnLane, z = exitZ, yaw = math.pi },
                { x = returnLane, z = 90, yaw = math.pi },
                { x = returnLane, z = 104, yaw = math.pi },
                { x = returnLane, z = rampFootZ + 2.4, yaw = math.pi },
            },
        },
    }
end

-- Three static, non-physical panels bolted to the transfer deck already in
-- the map. No masts and no new floor geometry: each panel is one thin part
-- with a SurfaceGui, exactly like the existing stencilled deck signage.
-- yaw 0 faces -Z (north); pi faces +Z (south); pi/2 faces -X (west).
function Plan.transferSigns()
    local ramp = LoadingDeck.ramp()
    local rampLeft = ramp.x - ramp.width / 2
    local deckWest = LoadingDeck.x - LoadingDeck.width / 2
    local deckSouth = LoadingDeck.z + LoadingDeck.depth / 2
    local deckNorth = LoadingDeck.z - LoadingDeck.depth / 2
    local deckBottom = LoadingDeck.top - LoadingDeck.height
    local underpassX = LoadingDeck.x - 3.4
    return {
        {
            id = "RAMP",
            label = "RAMP / UP",
            -- South fascia, just left of the ramp sweep, filling the band
            -- above the bay stencil so it reads from the uphill approach.
            x = rampLeft - 2.15,
            y = 7.95,
            z = deckSouth + 0.16,
            width = 4.2,
            height = 0.95,
            yaw = math.pi,
            maxDistance = 64,
        },
        {
            id = "UNDERPASS",
            label = "UNDERPASS",
            -- West deck face above the five-and-a-half-stud passage mouth,
            -- square to the eastbound turn at z = 89.5.
            x = deckWest - 0.06,
            y = 6.9,
            z = 89.3,
            width = 3.2,
            height = 0.9,
            yaw = math.pi / 2,
            maxDistance = 68,
        },
        {
            id = "YARD_EXIT",
            label = "YARD EXIT",
            -- Small plate in contact with the north deck underside, beside
            -- the exit line and above standing eye height.
            x = underpassX + 1.75,
            y = deckBottom - 0.21,
            z = deckNorth + 1.15,
            width = 2.6,
            height = 0.42,
            yaw = math.pi,
            maxDistance = 52,
        },
    }
end

return Plan
