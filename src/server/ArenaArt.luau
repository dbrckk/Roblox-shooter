-- IRON YARD / sunlit freight terminal environment art.
-- Core collision geometry is owned by MapService. These details cannot block
-- raycasts, movement, or PathfindingService and are locally culled on mobile.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SurvivalPlan = require(Shared:WaitForChild("SurvivalPlan"))
local CatwalkDeckPlan = require(Shared:WaitForChild("CatwalkDeckPlan"))
local LoadingDeckPlan = require(Shared:WaitForChild("LoadingDeckPlan"))
local WorldPbr = require(script.Parent:WaitForChild("WorldPbrMaterials"))
local RenderPipeline = require(Shared:WaitForChild("RenderPipelinePolicy"))
local WarehouseCladding = require(script.Parent:WaitForChild("WarehouseCladding"))
local WarehouseEntranceArt = require(script.Parent:WaitForChild("WarehouseEntranceArt"))
local InspectionStationArt = require(script.Parent:WaitForChild("InspectionStationArt"))
local CatwalkDeckArt = require(script.Parent:WaitForChild("CatwalkDeckArt"))
local FreightSurfaceArt = require(script.Parent:WaitForChild("FreightSurfaceArt"))
local YardWayfindingArt = require(script.Parent:WaitForChild("YardWayfindingArt"))
local PerimeterWallArt = require(script.Parent:WaitForChild("PerimeterWallArt"))
local ArenaArt = {}
local COLOR = {
    wall = Color3.fromRGB(136, 135, 125),
    steel = Color3.fromRGB(83, 96, 100),
    slate = Color3.fromRGB(62, 73, 76),
    sand = Color3.fromRGB(209, 197, 170),
    rust = Color3.fromRGB(164, 102, 72),
    orange = Color3.fromRGB(225, 168, 65),
    olive = Color3.fromRGB(108, 121, 98),
    ink = Color3.fromRGB(35, 42, 44),
    paper = Color3.fromRGB(245, 236, 217),
}

local function prop(parent, name, size, cf, color, material, tier)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = tier == "Core"
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = cf
    p.Color = color or COLOR.steel
    p.Material = material or Enum.Material.Metal
    p:SetAttribute("NeonArtTier", tier or "Detail")
    p.Parent = parent
    return p
end

local function span(parent, name, a, b, thickness, color, tier)
    local segment = b - a
    return prop(parent, name, Vector3.new(thickness, thickness, segment.Magnitude),
        CFrame.lookAt((a + b) * 0.5, b), color, Enum.Material.Metal, tier)
end

local function poster(parent, name, position, facing, message, color)
    local board = prop(parent, name, Vector3.new(16, 5.2, 0.25),
        CFrame.lookAt(position, position + facing), COLOR.ink, Enum.Material.Metal, "Core")
    local surface = Instance.new("SurfaceGui")
    surface.Name = "FreightSign"
    surface.Face = Enum.NormalId.Front
    surface.CanvasSize = Vector2.new(800, 260)
    surface.LightInfluence = 0.2
    surface.Parent = board

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundColor3 = COLOR.paper
    frame.BorderSizePixel = 0
    frame.Parent = surface
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 9
    stroke.Parent = frame
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 1, -30)
    title.Position = UDim2.fromOffset(20, 15)
    title.BackgroundTransparency = 1
    title.TextColor3 = COLOR.ink
    title.Font = Enum.Font.GothamBlack
    title.TextScaled = true
    title.TextWrapped = true
    title.Text = message
    title.Parent = frame
end

local function cornerCranes(parent)
    -- Silhouettes above the battle space: no added collision or cover.
    for i, v in ipairs({
        Vector3.new(-146, 0, -145), Vector3.new(146, 0, -145),
        Vector3.new(-146, 0, 145), Vector3.new(146, 0, 145),
    }) do
        local hue = i % 2 == 0 and COLOR.orange or COLOR.steel
        local y = 27
        prop(parent, "GANTRY / tower " .. i, Vector3.new(4.5, 54, 4.5),
            CFrame.new(v.X, y, v.Z), hue, Enum.Material.Metal, "Core")
        prop(parent, "GANTRY / safety base " .. i, Vector3.new(8.5, 2.4, 8.5),
            CFrame.new(v.X, 1.2, v.Z), COLOR.slate, Enum.Material.Metal, "Core")
        span(parent, "GANTRY / crossbeam " .. i,
            Vector3.new(v.X - 16, 54, v.Z),
            Vector3.new(v.X + 17, 54, v.Z), 2.4, hue, "Core")
        span(parent, "GANTRY / diagonal " .. i,
            Vector3.new(v.X, 38, v.Z),
            Vector3.new(v.X + (i % 2 == 0 and -15 or 15), 54, v.Z), 0.85,
            COLOR.sand, "Detail")
        prop(parent, "GANTRY / machinery pod " .. i, Vector3.new(8, 5, 7),
            CFrame.new(v.X, 57, v.Z), COLOR.slate, Enum.Material.Metal, "Core")
    end
end

-- Container detail is purely visual: the eight existing large box colliders in
-- MapService remain the only bullet / navigation geometry. Decorative layers
-- are thin, non-queryable and mobile-culled by their Detail tier.
local function freightSerial(parent, plate, id)
    local face = Instance.new("SurfaceGui")
    face.Name = "FreightSerial"
    face.Face = Enum.NormalId.Front
    face.CanvasSize = Vector2.new(420, 112)
    face.LightInfluence = 0.35
    face.Parent = plate

    local label = Instance.new("TextLabel")
    label.Name = "FreightIdentification"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = id
    label.TextColor3 = COLOR.ink
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = face
end

local function containerDetails(parent)
    for row = -1, 1 do
        for column = -1, 1 do
            if row ~= 0 or column ~= 0 then
                local x, z = column * 100, row * 103
                local id = string.format("%d:%d", row, column)
                local h = 15 + ((row + column + 6) % 3) * 6
                local mid = h / 2
                local trim = (row + column) % 2 == 0 and COLOR.sand or COLOR.slate
                local serial = string.format("IY-%02d%02d   24G1", row + 2, column + 2)

                -- Long corrugations make both side faces read like stamped
                -- freight steel instead of an untextured cuboid.
                for _, side in ipairs({ -1, 1 }) do
                    for rib = -4, 4 do
                        prop(parent, "FREIGHT / side flute " .. id .. ":" .. side .. ":" .. rib,
                            Vector3.new(0.18, h - 1.0, 0.38),
                            CFrame.new(x + side * 12.09, mid, z + rib * 2.2),
                            COLOR.steel, Enum.Material.Metal, "Detail")
                    end
                    -- Top and bottom longitudinal corner extrusions.
                    for _, level in ipairs({ 0.52, h - 0.52 }) do
                        prop(parent, "FREIGHT / side perimeter " .. id .. ":" .. side .. ":" .. level,
                            Vector3.new(0.25, 0.28, 21.5),
                            CFrame.new(x + side * 12.08, level, z),
                            trim, Enum.Material.Metal, "Core")
                    end
                end

                -- End doors: split vertical seams, locking rods and hinges.
                -- All metal trim remains inside 0.36 studs of the box.
                for _, face in ipairs({ -1, 1 }) do
                    local endZ = z + face * 11.16
                    for rib = -2, 2 do
                        prop(parent, "FREIGHT / end flute " .. id .. ":" .. face .. ":" .. rib,
                            Vector3.new(0.27, h - 1, 0.18),
                            CFrame.new(x + rib * 4.2, mid, endZ),
                            COLOR.steel, Enum.Material.Metal, "Detail")
                    end
                    prop(parent, "FREIGHT / door seam " .. id .. ":" .. face,
                        Vector3.new(0.14, h - 0.8, 0.20),
                        CFrame.new(x, mid, endZ + face * 0.07),
                        COLOR.ink, Enum.Material.Metal, "Core")
                    for _, side in ipairs({ -1, 1 }) do
                        prop(parent, "FREIGHT / locking rod " .. id .. ":" .. face .. ":" .. side,
                            Vector3.new(0.20, h - 1.2, 0.22),
                            CFrame.new(x + side * 3.1, mid, endZ + face * 0.12),
                            trim, Enum.Material.Metal, "Core")
                        for _, hingeHeight in ipairs({ 2.0, h - 2.0 }) do
                            prop(parent, "FREIGHT / hinge " .. id .. ":" .. face .. ":" .. side .. ":" .. hingeHeight,
                                Vector3.new(0.73, 0.42, 0.29),
                                CFrame.new(x + side * 11.15, hingeHeight, endZ + face * 0.13),
                                COLOR.ink, Enum.Material.Metal, "Detail")
                        end
                    end
                    for _, level in ipairs({ 0.45, h - 0.45 }) do
                        prop(parent, "FREIGHT / end perimeter " .. id .. ":" .. face .. ":" .. level,
                            Vector3.new(23.4, 0.27, 0.23),
                            CFrame.new(x, level, endZ + face * 0.12),
                            trim, Enum.Material.Metal, "Core")
                    end
                end

                -- Distinct readable identification on the front face.
                local tag = prop(parent, "FREIGHT / serial plate " .. id,
                    Vector3.new(6.3, 1.45, 0.20),
                    CFrame.new(x + 3.8, h - 2.15, z - 11.31),
                    COLOR.sand, Enum.Material.SmoothPlastic, "Core")
                freightSerial(parent, tag, serial)
                prop(parent, "FREIGHT / safety marking " .. id,
                    Vector3.new(2.15, 0.22, 0.19),
                    CFrame.new(x - 8.6, 2.1, z - 11.30),
                    COLOR.orange, Enum.Material.SmoothPlastic, "Detail")
            end
        end
    end
end
local function laneMarkings(parent)
    for _, side in ipairs({ -1, 1 }) do
        for index = -3, 3 do
            -- Broken yellow loading-lane lines, visible at ground level.
            prop(parent, "ROAD / dashed marking " .. side .. ":" .. index,
                Vector3.new(0.35, 0.045, 13),
                CFrame.new(side * 66, 0.047, index * 36),
                COLOR.orange, Enum.Material.SmoothPlastic, "Detail")
            prop(parent, "ROAD / loading bay marking " .. side .. ":" .. index,
                Vector3.new(11, 0.045, 0.30),
                CFrame.new(index * 37, 0.047, side * 141),
                COLOR.paper, Enum.Material.SmoothPlastic, "Detail")
        end
    end

    for i = 1, 10 do
        local x = -125 + (i - 1) * 27
        prop(parent, "WAREHOUSE / hazard stripe " .. i,
            Vector3.new(1.1, 0.045, 3.2),
            CFrame.new(x, 0.045, 66) * CFrame.Angles(0, math.rad(35), 0),
            i % 2 == 0 and COLOR.orange or COLOR.ink,
            Enum.Material.SmoothPlastic, "Detail")
    end
end

local function silhouettes(parent)
    -- Sparse static off-map buildings create depth without importing textures.
    -- These parts stay outside the 356x356 playfield.
    for index = 1, 20 do
        local direction = index % 2 == 0 and 1 or -1
        local x = direction * (209 + index % 3 * 20)
        local z = ((index * 43) % 370) - 185
        local height = 24 + (index * 17) % 43
        local facade = index % 3 == 0 and COLOR.sand or COLOR.wall
        prop(parent, "SKYLINE / warehouse " .. index,
            Vector3.new(32, height, 38),
            CFrame.new(x, height / 2 - 0.2, z),
            facade, Enum.Material.Concrete, "Detail")
        -- Each warehouse now has an actual roof, parapet and loading-bay
        -- language rather than twenty identical plain rectangular boxes.
        local roof = prop(parent, "SKYLINE / roof " .. index,
            Vector3.new(35, 1.1, 40),
            CFrame.new(x, height + 0.26, z),
            index % 2 == 0 and COLOR.slate or COLOR.steel,
            Enum.Material.Metal, "Detail")
        roof.CastShadow = false
        for bay = -1, 1 do
            local facingX = x - direction * 16.13
            local shutter = prop(parent, "SKYLINE / dock shutter " .. index .. ":" .. bay,
                Vector3.new(0.19, math.min(12, height * 0.38), 8),
                CFrame.new(facingX, math.min(7, height * 0.25), z + bay * 11),
                COLOR.slate, Enum.Material.Metal, "Detail")
            shutter.CastShadow = false
            local warning = prop(parent, "SKYLINE / dock header " .. index .. ":" .. bay,
                Vector3.new(0.22, 0.34, 8.3),
                CFrame.new(facingX - direction * 0.1, math.min(14, height * 0.46), z + bay * 11),
                COLOR.orange, Enum.Material.Metal, "Detail")
            warning.CastShadow = false
        end
        if index % 4 == 0 then
            local ventilation = prop(parent, "SKYLINE / extractor " .. index,
                Vector3.new(5, 4.8, 5),
                CFrame.new(x - 7, height + 2.7, z + 10),
                COLOR.ink, Enum.Material.Metal, "Detail")
            ventilation.CastShadow = false
        end
    end
end

-- Secondary architecture: real industrial scale without changing any map collider.
-- Every component is non-colliding, non-queryable and locally LOD-culled.
-- Platforms, freight containers and warehouse gameplay volumes are unchanged.
local function warehouseArchitecture(parent)
    local roofHeight = 21.5
    -- Open roof trusses are readable from ground level and make the central
    -- processing bay feel like a large industrial building instead of a maze.
    for bay = 0, 4 do
        local z = -22 + bay * 20
        for _, side in ipairs({ -1, 1 }) do
            prop(parent, "WAREHOUSE / roof column " .. bay .. ":" .. side,
                Vector3.new(0.95, 6.2, 0.95),
                CFrame.new(side * 29, 19.1, z), COLOR.slate, Enum.Material.Metal, "Core")
            span(parent, "WAREHOUSE / diagonal brace " .. bay .. ":" .. side,
                Vector3.new(side * 29, 20.3, z),
                Vector3.new(side * 18, roofHeight + 1.2, z),
                0.34, COLOR.steel, "Detail")
        end
        span(parent, "WAREHOUSE / overhead truss " .. bay,
            Vector3.new(-30, roofHeight, z),
            Vector3.new(30, roofHeight, z), 0.72, COLOR.steel, "Core")
        prop(parent, "WAREHOUSE / truss center splice " .. bay,
            Vector3.new(1.3, 1.0, 0.85), CFrame.new(0, roofHeight, z),
            COLOR.sand, Enum.Material.Metal, "Detail")
    end

    -- Longitudinal roof purlins keep an uninterrupted open-floor shooting
    -- lane. They cast only strategic core shadows, never physical collision.
    for _, x in ipairs({ -28, -15, 0, 15, 28 }) do
        prop(parent, "WAREHOUSE / roof purlin " .. x,
            Vector3.new(0.43, 0.42, 86), CFrame.new(x, roofHeight + 1.0, 18),
            COLOR.slate, Enum.Material.Metal, "Detail")
    end
end

-- A recognisable pitched warehouse roof is missing from the original open
-- trusses. These sheets form a visual canopy without becoming gameplay cover:
-- they never collide, receive raycasts, or alter pathfinding. Shadow casting
-- is disabled to preserve the already-tested bright daytime combat contrast.
local function warehouseRoof(parent)
    local roofY = 24.5
    for _, side in ipairs({ -1, 1 }) do
        local sheet = prop(parent, "ROOF / pitched corrugated shell " .. side,
            Vector3.new(28.6, 0.33, 88),
            CFrame.new(side * 16.7, roofY - 0.55, 18)
                * CFrame.Angles(0, 0, side * math.rad(-8)),
            COLOR.slate, Enum.Material.Metal, "Core")
        sheet.CastShadow = false
        -- Two actual roof sheets dominate the Android upward view. Apply
        -- existing approved warehouse steel instead of flat native Metal.
        -- Visual-only parts: no collision, ray query or extra texture IDs.
        -- ECO still selects their original native Metal locally.
        WorldPbr.apply(sheet, "warehouse_steel")
        -- Rolled metal seams provide a broad material rhythm from ground
        -- and from elevated catwalks, without uploading texture assets.
        for index = -4, 4 do
            local z = 18 + index * 10
            local ridge = prop(parent, "ROOF / rolled seam " .. side .. ":" .. index,
                Vector3.new(28.8, 0.13, 0.22),
                CFrame.new(side * 16.7, roofY - 0.30, z)
                    * CFrame.Angles(0, 0, side * math.rad(-8)),
                COLOR.steel, Enum.Material.Metal, "Detail")
            ridge.CastShadow = false
        end
        -- Fascia, downspout, and low wall/roof interface.
        local gutter = prop(parent, "ROOF / drainage gutter " .. side,
            Vector3.new(0.47, 0.31, 89),
            CFrame.new(side * 30.0, 21.8, 18),
            COLOR.ink, Enum.Material.Metal, "Core")
        gutter.CastShadow = false
        for _, z in ipairs({ -21, 58 }) do
            prop(parent, "ROOF / exterior downpipe " .. side .. ":" .. z,
                Vector3.new(0.29, 17, 0.29),
                CFrame.new(side * 30.17, 9.1, z),
                COLOR.steel, Enum.Material.Metal, "Detail")
        end
    end

    -- Glazed clerestory is genuinely open to the daylight: no opaque roof
    -- plate is hidden below it, so it does not make the battlefield darker.
    for bay = 0, 4 do
        local z = -18 + bay * 19.5
        local pane = prop(parent, "ROOF / skylight glass " .. bay,
            Vector3.new(4.6, 0.12, 13.7),
            CFrame.new(0, 24.0, z), Color3.fromRGB(184, 215, 222),
            Enum.Material.Glass, "Detail")
        pane.Transparency = 0.52
        pane.CastShadow = false
        for _, side in ipairs({ -1, 1 }) do
            local rail = prop(parent, "ROOF / skylight framing " .. bay .. ":" .. side,
                Vector3.new(0.18, 0.26, 14),
                CFrame.new(side * 2.40, 24.1, z),
                COLOR.ink, Enum.Material.Metal, "Detail")
            rail.CastShadow = false
        end
    end

    -- Four industrial rooftop exhausts have readable slatted silhouettes.
    -- Their opaque parts are decoration only. A stable core-tagged base is
    -- used by client-side air movement even if detail LOD is culled.
    for _, side in ipairs({ -1, 1 }) do
        for _, z in ipairs({ -3, 43 }) do
            local id = tostring(side) .. ":" .. tostring(z)
            local x = side * 20
            local base = prop(parent, "ROOF / extraction duct " .. id,
                Vector3.new(3.1, 2.5, 3.1),
                CFrame.new(x, 25.8, z), COLOR.steel, Enum.Material.Metal, "Core")
            base.CastShadow = false
            base:SetAttribute("IronYardExhaustVent", true)
            local cap = prop(parent, "ROOF / louver hood " .. id,
                Vector3.new(4.2, 0.34, 4.2),
                CFrame.new(x, 27.2, z), COLOR.ink, Enum.Material.Metal, "Detail")
            cap.CastShadow = false
            for blade = -1, 1 do
                local louver = prop(parent, "ROOF / louver blade " .. id .. ":" .. blade,
                    Vector3.new(3.2, 0.16, 0.41),
                    CFrame.new(x, 26.9, z + blade * 0.83)
                        * CFrame.Angles(math.rad(-17), 0, 0),
                    COLOR.slate, Enum.Material.Metal, "Detail")
                louver.CastShadow = false
            end
        end
    end
end

local function catwalkSafety(parent)
    for _, side in ipairs({ -1, 1 }) do
        local cx = side * 118
        -- MapService's elevated catwalk occupies x=86..150 and z=-26..26,
        -- its top surface is y=13; all these pieces are visual only.
        for _, edge in ipairs({ -1, 1 }) do
            local z = edge * 25.4
            for index, segment in ipairs(CatwalkDeckPlan.deckEdgeSegments(side, edge, 30.75)) do
                local key = side .. ":" .. edge .. ":" .. index
                local x = cx + segment.center
                prop(parent, "CATWALK / safety rail " .. key,
                    Vector3.new(segment.width, 0.33, 0.32), CFrame.new(x, 17.0, z),
                    COLOR.orange, Enum.Material.Metal, "Detail")
                prop(parent, "CATWALK / kick plate " .. key,
                    Vector3.new(segment.width, 0.55, 0.17), CFrame.new(x, 13.3, z),
                    COLOR.ink, Enum.Material.Metal, "Detail")

                local postSpan = segment.width - 1.5
                local intervals = math.ceil(postSpan / 10)
                for post = 0, intervals do
                    local postX = x + postSpan * (post / intervals - 0.5)
                    prop(parent, "CATWALK / rail post " .. key .. ":" .. post,
                        Vector3.new(0.35, 4.1, 0.35), CFrame.new(postX, 15.0, z),
                        COLOR.slate, Enum.Material.Metal, "Detail")
                end
            end
        end
        -- Deck drainage channels add large-scale texture to the platform
        -- without the expense of full PBR maps before Studio asset import.
        for index = 1, 5 do
            local x = cx - 30 + index * 10
            prop(parent, "CATWALK / drain grate " .. side .. ":" .. index,
                Vector3.new(0.19, 0.05, 42), CFrame.new(x, 13.045, 0),
                COLOR.ink, Enum.Material.Metal, "Detail")
        end
        for _, z in ipairs({ -18, 18 }) do
            prop(parent, "CATWALK / warning panel " .. side .. ":" .. z,
                Vector3.new(10, 0.052, 1.0), CFrame.new(cx, 13.055, z),
                COLOR.orange, Enum.Material.SmoothPlastic, "Detail")
        end
    end
end

local function gantryRigging(parent)
    -- Four LARGE visible mechanical trolley assemblies. Each is a separate
    -- anchored Model with no collisions, touches, or raycast participation.
    -- A local client animation moves only these cosmetics along the crane rail.
    for i, v in ipairs({
        Vector3.new(-146, 0, -145), Vector3.new(146, 0, -145),
        Vector3.new(-146, 0, 145), Vector3.new(146, 0, 145),
    }) do
        local trolleyX = v.X + (i % 2 == 0 and -8 or 8)
        local assembly = Instance.new("Model")
        assembly.Name = "IRON YARD / trolley assembly " .. i
        assembly:SetAttribute("IronYardGantryMover", true)
        assembly:SetAttribute("IronYardGantryIndex", i)
        prop(assembly, "GANTRY / trolley carriage " .. i, Vector3.new(6, 1.2, 5.2),
            CFrame.new(trolleyX, 52.0, v.Z), COLOR.ink, Enum.Material.Metal, "Core")
        for _, dx in ipairs({ -2.1, 2.1 }) do
            for _, dz in ipairs({ -1.6, 1.6 }) do
                prop(assembly, "GANTRY / winch cable " .. i .. ":" .. dx .. ":" .. dz,
                    Vector3.new(0.10, 11.0, 0.10),
                    CFrame.new(trolleyX + dx, 45.5, v.Z + dz),
                    COLOR.slate, Enum.Material.Metal, "Detail")
            end
        end
        prop(assembly, "GANTRY / container spreader " .. i,
            Vector3.new(12.6, 0.9, 4.8), CFrame.new(trolleyX, 39.8, v.Z),
            COLOR.orange, Enum.Material.Metal, "Core")
        for _, dx in ipairs({ -5.7, 5.7 }) do
            prop(assembly, "GANTRY / spreader foot " .. i .. ":" .. dx,
                Vector3.new(0.7, 1.35, 4.5), CFrame.new(trolleyX + dx, 39.0, v.Z),
                COLOR.ink, Enum.Material.Metal, "Detail")
        end
        -- A locally animated warning light is visible from the upper walkways.
        -- The actual PointLight is instantiated ONLY on nearby high-quality
        -- clients; the server sends no animated properties or light updates.
        local beacon = prop(assembly, "GANTRY / beacon " .. i,
            Vector3.new(0.9, 0.56, 0.9),
            CFrame.new(trolleyX, 53.0, v.Z),
            COLOR.orange, Enum.Material.Glass, "Detail")
        beacon.Transparency = 0.14
        beacon:SetAttribute("IronYardGantryBeacon", true)
        assembly.Parent = parent
    end
end


-- Dedicated overhead industrial fixtures add a legible light rhythm:
-- frosted lenses, protective housings and visible structure at catwalks.
-- NO real light instances or dynamic updates on the server. Nearby clients
-- enable only their nearest lamps according to the graphics preset.
local function industrialLightFixtures(parent)
    local function fixture(name, position, size, role)
        local shell = prop(parent, "LIGHTING / housing " .. name,
            size + Vector3.new(0.42, 0.34, 0.42),
            CFrame.new(position + Vector3.new(0, 0.19, 0)),
            COLOR.ink, Enum.Material.Metal, "Core")
        shell.CastShadow = false
        local lens = prop(parent, "LIGHTING / diffuser " .. name,
            size, CFrame.new(position), COLOR.paper,
            Enum.Material.Glass, "Core")
        lens.CastShadow = false
        lens.Transparency = 0.10
        lens:SetAttribute("IronYardLightFixture", true)
        lens:SetAttribute("IronYardLightRole", role)
        for _, side in ipairs({ -1, 1 }) do
            local clip = prop(parent, "LIGHTING / cage " .. name .. ":" .. side,
                Vector3.new(0.13, 0.16, size.Z + 0.22),
                CFrame.new(position.X + side * (size.X * 0.46),
                    position.Y - 0.09, position.Z),
                COLOR.slate, Enum.Material.Metal, "Detail")
            clip.CastShadow = false
        end
    end
    -- Warehouse is open to daylight: lights are gentle accents, never
    -- the sole source of illumination or a dark dynamic/night cycle.
    for _, x in ipairs({ -19, 0, 19 }) do
        for _, z in ipairs({ -9, 22, 50 }) do
            fixture("warehouse " .. x .. ":" .. z,
                Vector3.new(x, 20.1, z), Vector3.new(4.7, 0.17, 2.1),
                "WAREHOUSE")
        end
    end
    for _, side in ipairs({ -1, 1 }) do
        for _, z in ipairs({ -16, 16 }) do
            fixture("catwalk " .. side .. ":" .. z,
                Vector3.new(side * 118, 20.3, z),
                Vector3.new(3.3, 0.15, 1.6), "CATWALK")
        end
    end
end

-- Large, low-cost surface wear gives the industrial floor material scale.
-- These decals are actual non-queryable thin parts and therefore cannot
-- change bullet impacts, floor clearance, jump behavior or pathfinding.
local function groundWear(parent)
    local oil = Color3.fromRGB(54, 58, 54)
    local dust = Color3.fromRGB(136, 126, 111)
    for _, side in ipairs({ -1, 1 }) do
        for index = 1, 8 do
            local z = -127 + (index - 1) * 35
            local x = side * (72 + index % 3 * 9)
            local angle = (index % 4 - 1.5) * 0.09
            local scuff = prop(parent, "WEAR / tire scuff " .. side .. ":" .. index,
                Vector3.new(1.35, 0.014, 12 + index % 3 * 3),
                CFrame.new(x, 0.023, z) * CFrame.Angles(0, angle, 0),
                oil, Enum.Material.Concrete, "Detail")
            scuff.Transparency = 0.36 + (index % 3) * 0.13
            scuff.CastShadow = false
            local companion = prop(parent, "WEAR / paired tire " .. side .. ":" .. index,
                Vector3.new(0.72, 0.014, 10 + index % 3 * 3),
                CFrame.new(x + side * 4.1, 0.024, z + 2)
                    * CFrame.Angles(0, angle, 0),
                oil, Enum.Material.Concrete, "Detail")
            companion.Transparency = 0.56
            companion.CastShadow = false
        end
    end
    for i = 1, 12 do
        local x = ((i * 71) % 230) - 115
        local z = ((i * 53) % 270) - 135
        local stain = prop(parent, "WEAR / settled freight dust " .. i,
            Vector3.new(4 + i % 3 * 2, 0.014, 3.5 + i % 4),
            CFrame.new(x, 0.025, z) * CFrame.Angles(0, i * 0.41, 0),
            dust, Enum.Material.Concrete, "Detail")
        stain.Transparency = 0.68
        stain.CastShadow = false
    end
end

local function transferLabel(part, text, face, canvasSize, maxDistance, color)
    local gui = Instance.new("SurfaceGui")
    gui.Face = face
    gui.CanvasSize = canvasSize
    gui.LightInfluence = 0.35
    gui.MaxDistance = maxDistance
    gui.Parent = part

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(0.94, 0.9)
    label.Position = UDim2.fromScale(0.03, 0.05)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = text
    label.TextScaled = true
    label.TextColor3 = color
    label.Parent = gui
end

local function transferDeck(decor, arena)
    local deck = arena:FindFirstChild(LoadingDeckPlan.DECK_NAME)
    local ramp = arena:FindFirstChild(LoadingDeckPlan.RAMP_NAME)
    if not deck or not ramp then return end

    local origin = deck.CFrame
    local top = deck.Size.Y / 2
    for index = -1, 1 do
        prop(decor, "TRANSFER / anti-slip deck plate " .. index,
            Vector3.new(5.44, 0.025, 11.66), origin * CFrame.new(index * 5.55, top + 0.008, 0),
            index == 0 and COLOR.steel or COLOR.slate, Enum.Material.DiamondPlate, "Core")
    end

    for _, face in ipairs({ -1, 1 }) do
        local edge = face * deck.Size.Z / 2
        local frame = origin * CFrame.new(0, -0.22, edge + face * 0.048)
            * CFrame.Angles(0, face > 0 and math.pi or 0, 0)
        prop(decor, "TRANSFER / steel fascia " .. face, Vector3.new(16.8, 1.84, 0.1),
            frame, COLOR.ink, Enum.Material.Metal, "Core")
        local stencilled = prop(decor, "TRANSFER / bay designation " .. face, Vector3.new(6.6, 1.22, 0.05),
            frame * CFrame.new(face * 3.8, 0.05, -0.083), COLOR.steel, Enum.Material.Metal, "Core")
        transferLabel(stencilled, "06 / TRANSFER", Enum.NormalId.Front,
            Vector2.new(520, 95), 75, COLOR.paper)
    end

    local marker = LoadingDeckPlan.descentMarker(deck.Size.Z, ramp.Size.X)
    local rampX = origin:PointToObjectSpace(ramp.Position).X
    local plaque = prop(decor, "TRANSFER / yard ramp descent label",
        Vector3.new(marker.labelWidth, 0.028, marker.labelDepth),
        origin * CFrame.new(rampX, top + 0.043, marker.labelZ) * CFrame.Angles(0, math.pi, 0),
        COLOR.ink, Enum.Material.SmoothPlastic, "Core")
    transferLabel(plaque, "YARD RAMP", Enum.NormalId.Top, Vector2.new(430, 129), 56, COLOR.orange)

    local arrow = origin * CFrame.new(rampX, top + 0.047, marker.arrowZ) * CFrame.Angles(0, math.pi, 0)
    for _, side in ipairs({ -1, 1 }) do
        prop(decor, "TRANSFER / yard ramp descent chevron " .. side, Vector3.new(1.64, 0.026, 0.24),
            arrow * CFrame.new(side * 0.56, 0, 0) * CFrame.Angles(0, side * math.rad(37), 0),
            COLOR.orange, Enum.Material.SmoothPlastic, "Core")
    end

    local rampTop = ramp.Size.Y / 2
    local rampEdge = ramp.Size.X / 2 - 0.22
    for _, side in ipairs({ -1, 1 }) do
        prop(decor, "TRANSFER / ramp edge stripe " .. side,
            Vector3.new(0.18, 0.024, ramp.Size.Z - 0.5),
            ramp.CFrame * CFrame.new(side * rampEdge, rampTop + 0.018, 0),
            COLOR.orange, Enum.Material.SmoothPlastic, "Core")
    end
    for _, offset in ipairs({ -0.31, 0, 0.31 }) do
        prop(decor, "TRANSFER / ramp tread seam",
            Vector3.new(6.2, 0.018, 0.10), ramp.CFrame * CFrame.new(0, rampTop + 0.012, ramp.Size.Z * offset),
            COLOR.slate, Enum.Material.Metal, "Detail")
    end
end

function ArenaArt.build(arena)
    -- Internal folder identifier retained for the existing client LOD script.
    local previous = arena:FindFirstChild("NeonStrikeDecor")
    if previous then previous:Destroy() end
    local decor = Instance.new("Folder")
    decor.Name = "NeonStrikeDecor"
    decor.Parent = arena

    -- Repeated perimeter bracing gives walls material scale rather than glowing grids.
    for _, side in ipairs({ -1, 1 }) do
        for i = -3, 3 do
            local n = i * 43
            prop(decor, "BOUNDARY / upright EW " .. side .. ":" .. i,
                Vector3.new(1.2, 25, 2.8), CFrame.new(side * 173.9, 12.5, n),
                COLOR.slate, Enum.Material.Metal, "Core")
            prop(decor, "BOUNDARY / upright NS " .. side .. ":" .. i,
                Vector3.new(2.8, 25, 1.2), CFrame.new(n, 12.5, side * 173.9),
                COLOR.slate, Enum.Material.Metal, "Core")
        end
        span(decor, "BOUNDARY / cable service " .. side,
            Vector3.new(side * 170, 29, -153), Vector3.new(side * 170, 29, 153),
            1.25, COLOR.steel, "Core")
    end

    -- Elevated freight shuttle on the north skyline. Outside all playable lanes.
    prop(decor,"RAIL / viaduct",Vector3.new(218,4,12),CFrame.new(0,29,-201),COLOR.slate,Enum.Material.Concrete,"Core")
    for x=-96,96,48 do
        prop(decor,"RAIL / pier",Vector3.new(7,28,8),CFrame.new(x,14,-201),COLOR.wall,Enum.Material.Concrete,"Core")
    end
    for i=-2,2 do
        local x=i*36
        local cab=i==-2
        prop(decor,"RAIL / wagon",Vector3.new(34,11,10),CFrame.new(x,37,-201),
            cab and COLOR.orange or COLOR.steel,Enum.Material.Metal,"Core")
        prop(decor,"RAIL / livery",Vector3.new(34,1.4,0.2),CFrame.new(x,34,-195.9),
            cab and COLOR.paper or Color3.fromRGB(54,199,192),Enum.Material.Metal,"Core")
        for j=-1,1 do
            prop(decor,"RAIL / glazing",Vector3.new(8,3,0.2),CFrame.new(x+10*j,39,-195.9),
                COLOR.ink,Enum.Material.Glass,"Detail")
        end
    end
    laneMarkings(decor)
    containerDetails(decor)
    cornerCranes(decor)
    warehouseArchitecture(decor)
    WarehouseCladding.decorate(decor, arena)
    WarehouseEntranceArt.decorate(decor, arena)
    InspectionStationArt.decorate(decor, arena)
    transferDeck(decor, arena)
    warehouseRoof(decor)
    CatwalkDeckArt.decorate(decor, arena)
    catwalkSafety(decor)
    gantryRigging(decor)
    industrialLightFixtures(decor)
    groundWear(decor)
    FreightSurfaceArt.decorate(decor)
    YardWayfindingArt.decorate(decor,SurvivalPlan.ENABLED)
    PerimeterWallArt.decorate(decor, arena)
    silhouettes(decor)

    local yardTitle = SurvivalPlan.ENABLED and SurvivalPlan.TITLE or "IRON YARD"
    poster(decor, "SIGN / west logistics", Vector3.new(-142, 17, 134),
        Vector3.new(0, 0, -1), yardTitle .. "\nWEST FREIGHT", COLOR.olive)
    poster(decor, "SIGN / east logistics", Vector3.new(142, 17, 134),
        Vector3.new(0, 0, -1), yardTitle .. "\nEAST FREIGHT", COLOR.rust)
    poster(decor, "SIGN / safety", Vector3.new(0, 15, -169),
        Vector3.new(0, 0, 1), "LOADING ZONE\nAUTHORIZED PERSONNEL", COLOR.orange)
end

local function effect(name, className)
    local previous = Lighting:FindFirstChild(name)
    if previous and not previous:IsA(className) then
        previous:Destroy()
        previous = nil
    end
    if not previous then
        previous = Instance.new(className)
        previous.Name = name
        previous.Parent = Lighting
    end
    return previous
end

function ArenaArt.applyLighting()
    local grade = effect("IronYardGrade", "ColorCorrectionEffect")
    grade.Brightness = 0.01
    grade.Contrast = 0.07
    grade.Saturation = -0.025
    grade.TintColor = Color3.fromRGB(255, 250, 241)
    grade.Enabled = true

    local sky = Lighting:FindFirstChild("IronYardSky")
    if not sky then
        sky = Instance.new("Sky")
        sky.Name = "IronYardSky"
        sky.Parent = Lighting
    end
    local faces = RenderPipeline.skybox()
    sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt = faces[1], faces[2], faces[3]
    sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = faces[4], faces[5], faces[6]
    sky.CelestialBodiesShown = true
    sky.StarCount = 0
    sky.SunAngularSize = 8
    sky.MoonAngularSize = 6
    Lighting.EnvironmentDiffuseScale = 0.72
    Lighting.EnvironmentSpecularScale = 0.8
    Lighting.ShadowSoftness = 0.32

    -- Remove the previous neon-era glow instead of stacking post-processing.
    for _, name in ipairs({ "NeonStrikeBloom", "NeonStrikeGrade" }) do
        local previous = Lighting:FindFirstChild(name)
        if previous then previous:Destroy() end
    end
    local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
    if bloom then bloom.Enabled = false end

    local atmosphere = Lighting:FindFirstChild("IronYardAtmosphere")
    if not atmosphere then
        atmosphere = Instance.new("Atmosphere")
        atmosphere.Name = "IronYardAtmosphere"
        atmosphere.Parent = Lighting
    end
    atmosphere.Density = 0.13
    atmosphere.Haze = 0.45
    atmosphere.Glare = 0
    atmosphere.Color = Color3.fromRGB(219, 223, 215)
    atmosphere.Decay = Color3.fromRGB(182, 190, 196)
end

return ArenaArt
