-- IRON YARD / sorting hall built on demand for a duel series.
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Plan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DuelSpawnPlan"))
local WorldPbr = require(script.Parent:WaitForChild("WorldPbrMaterials"))

local SortingBay = {}
local model
local bay = Plan.SortingBay

local INK = Color3.fromRGB(55, 63, 67)
local STEEL = Color3.fromRGB(133, 148, 152)
local CONCRETE = Color3.fromRGB(158, 164, 159)
local AMBER = Color3.fromRGB(237, 177, 86)
local BLUE = Color3.fromRGB(112, 182, 195)
local WHITE = Color3.fromRGB(234, 242, 222)
local BELT = Color3.fromRGB(66, 76, 77)
local ZINC = Color3.fromRGB(166, 176, 172)
local origin = Vector3.new(bay.originX, 0, 0)

function SortingBay.build()
    if model and model.Parent == Workspace then return end

    local hall = Instance.new("Model")
    hall.Name = bay.modelName
    hall.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

    local dressing = Instance.new("Folder")
    dressing.Name = "Sorting Bay dressing"
    dressing.Parent = hall

    local function part(name, size, offset, color, material, decoration, parent)
        local block = Instance.new("Part")
        block.Name = name
        block.Anchored = true
        block.CanTouch = false
        block.CanCollide = not decoration
        block.CanQuery = not decoration
        block.CastShadow = not decoration
        block.Size = size
        block.Position = origin + offset
        block.Color = color
        block.Material = material
        block.Parent = parent or hall
        return block
    end

    local function art(name, size, offset, color, material)
        return part(name, size, offset, color, material, true, dressing)
    end

    local function wallSign(name, text, x, y, z, side, color, width, height, parent)
        local plate = part(name, Vector3.new(width, height, 0.20),
            Vector3.new(x, y, z), INK, Enum.Material.SmoothPlastic, true, parent)
        local sign = Instance.new("SurfaceGui")
        sign.Face = side == 1 and Enum.NormalId.Front or Enum.NormalId.Back
        sign.CanvasSize = Vector2.new(width * 20, height * 20)
        sign.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
        sign.LightInfluence = 0.15
        sign.MaxDistance = 156
        sign.Parent = plate
        local label = Instance.new("TextLabel")
        label.Position = UDim2.fromScale(0.04, 0.08)
        label.Size = UDim2.fromScale(0.92, 0.84)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextScaled = true
        label.TextColor3 = color
        label.Parent = sign
    end

    local width, depth, height = bay.halfWidth * 2, bay.halfDepth * 2, bay.height
    local floor = part("Sorting floor", Vector3.new(width + 4, 2, depth + 4),
        Vector3.new(0, -1, 0), CONCRETE, Enum.Material.Concrete)
    WorldPbr.apply(floor, "yard_asphalt")

    -- Paint the same ground marks at mirrored spawn pads, off the center of aim.
    for _, pad in ipairs(bay.pads) do
        local color = pad.x == 0 and WHITE or (pad.x < 0 and BLUE or AMBER)
        for _, edge in ipairs({ -3, 3 }) do
            art("Duel spawn marking", Vector3.new(4.8, 0.025, 0.20),
                Vector3.new(pad.x, 0.024, pad.z + edge), color, Enum.Material.SmoothPlastic)
        end
    end

    for _, side in ipairs({ -1, 1 }) do
        local color = side == 1 and AMBER or BLUE
        local wall = part("Service bulkhead", Vector3.new(2, height, depth),
            Vector3.new(side * bay.halfWidth, height / 2, 0), STEEL, Enum.Material.Metal)
        WorldPbr.apply(wall, "warehouse_steel")
        local endWall = part("Dispatch wall", Vector3.new(width + 2, height, 2),
            Vector3.new(0, height / 2, side * bay.halfDepth), STEEL, Enum.Material.Metal)
        WorldPbr.apply(endWall, "warehouse_steel")
        local shutter = part("Dispatch shutter", Vector3.new(24, 16, 0.18),
            Vector3.new(0, 8, side * (bay.halfDepth - 1.12)), INK, Enum.Material.Metal, true)
        WorldPbr.apply(shutter, "warehouse_steel")
        for index = 1, 8 do
            part("Shutter rib", Vector3.new(24, 0.12, 0.26),
                Vector3.new(0, index * 1.75, side * (bay.halfDepth - 1.22)), STEEL, Enum.Material.Metal, true)
        end

        local signZ = side * (bay.halfDepth - 1.20)
        wallSign("Dock wayfinding", side == 1 and "SOUTH DISPATCH" or "NORTH INTAKE",
            0, 18, signZ, side, WHITE, 24, 3.6)
        wallSign("West lane wayfinding", "WEST / INTAKE",
            -39, 9, signZ, side, BLUE, 20, 3.2)
        wallSign("East lane wayfinding", "EAST / DISPATCH",
            39, 9, signZ, side, AMBER, 20, 3.2)

        -- Two long, open service routes read differently from the central cover.
        part("Service lane edge", Vector3.new(0.46, 0.05, depth - 12),
            Vector3.new(side * 39, 0.035, 0), color, Enum.Material.SmoothPlastic, true)
        part("Gate threshold", Vector3.new(28, 0.05, 0.5),
            Vector3.new(0, 0.04, side * 69), color, Enum.Material.SmoothPlastic, true)
        for _, z in ipairs({ -56, -28, 0, 28, 56 }) do
            part("Bulkhead column", Vector3.new(1.4, height, 2.4),
                Vector3.new(side * (bay.halfWidth - 1.6), height / 2, z), INK, Enum.Material.Metal, true)
        end

        local roof = part("Roof decking", Vector3.new(40, 1, depth + 2),
            Vector3.new(side * 36, height + 0.5, 0), STEEL, Enum.Material.Metal)
        WorldPbr.apply(roof, "warehouse_steel")
    end

    local skylight = part("Skylight", Vector3.new(32, 1, depth + 2),
        Vector3.new(0, height + 0.5, 0), WHITE, Enum.Material.Glass)
    skylight.Transparency = 0.50
    skylight.CastShadow = false

    for _, z in ipairs({ -58, -29, 0, 29, 58 }) do
        part("Roof truss", Vector3.new(width, 1.0, 1.3), Vector3.new(0, height - 1.3, z),
            INK, Enum.Material.Metal, true)
    end
    for _, position in ipairs({ {-33, -58}, {33, -58}, {0, 0}, {-33, 58}, {33, 58} }) do
        local fixture = part("Sort line lighting", Vector3.new(15, 0.22, 0.65),
            Vector3.new(position[1], height - 2, position[2]), WHITE, Enum.Material.SmoothPlastic, true)
        fixture:SetAttribute("IronYardLightFixture", true)
        fixture:SetAttribute("IronYardLightRole", "SORTING_BAY")
    end

    for index, cover in ipairs(bay.covers) do
        local count = index == 1 and 1 or 2
        for mirror = 1, count do
            local side = mirror == 1 and 1 or -1
            local center = Vector3.new(cover.x * side, cover.h / 2, cover.z * side)
            local size = Vector3.new(cover.w, cover.h, cover.d)
            local tint = index == 1 and STEEL or (side == 1 and Color3.fromRGB(156, 112, 68)
                or Color3.fromRGB(76, 119, 138))
            local main = part(cover.name, size, center, tint, Enum.Material.Metal)
            main:SetAttribute("MantleTarget", true)
            WorldPbr.apply(main, cover.material)
            part("Folded steel cap", Vector3.new(cover.w - 0.06, 0.10, cover.d - 0.06),
                center + Vector3.new(0, cover.h / 2 - 0.027, 0),
                INK, Enum.Material.SmoothPlastic, true)
            for _, face in ipairs({ -1, 1 }) do
                part("Handling stripe", Vector3.new(cover.w - 0.6, 0.22, 0.025),
                    center + Vector3.new(0, -cover.h * 0.22, face * (cover.d / 2 + 0.009)),
                    AMBER, Enum.Material.SmoothPlastic, true)
            end

            if index == 1 then
                -- The physical cover is also the conveyor body. The deck and
                -- rollers sit inside its footprint and are purely cosmetic.
                art("Conveyor deck", Vector3.new(cover.w - 1.7, 0.035, cover.d - 1.8),
                    center + Vector3.new(0, cover.h / 2 + 0.043, 0), BELT, Enum.Material.SmoothPlastic)
                for roller = -4, 4 do
                    art("Conveyor roller", Vector3.new(cover.w - 2.2, 0.055, 0.20),
                        center + Vector3.new(0, cover.h / 2 + 0.075, roller * (cover.d - 4) / 9),
                        ZINC, Enum.Material.Metal)
                end
                for _, edge in ipairs({ -1, 1 }) do
                    art("Conveyor edge rail", Vector3.new(0.18, 0.056, cover.d - 1.3),
                        center + Vector3.new(edge * (cover.w / 2 - 0.6), cover.h / 2 + 0.054, 0),
                        AMBER, Enum.Material.SmoothPlastic)
                    wallSign("Conveyor identification", "SORT LINE 01", center.X, cover.h * 0.70,
                        center.Z + edge * (cover.d / 2 + 0.115), -edge, WHITE, cover.w * 0.52, 1.55, dressing)
                end
            else
                -- Present the same prop finish on both approach faces. Scale
                -- all artwork from the physical cover rather than a second map.
                for _, face in ipairs({ -1, 1 }) do
                    local z = face * (cover.d / 2 + 0.032)
                    if index == 2 then
                        art("Cargo seam", Vector3.new(cover.w - 0.5, 0.12, 0.055),
                            center + Vector3.new(0, cover.h * 0.09, z),
                            ZINC, Enum.Material.Metal)
                    elseif index == 3 then
                        art("Pallet skid", Vector3.new(cover.w - 0.45, 0.42, 0.055),
                            center + Vector3.new(0, -cover.h * 0.41, z),
                            INK, Enum.Material.Wood)
                    else
                        for vent = 0, 2 do
                            art("Cabinet vent", Vector3.new(cover.w * 0.48, 0.096, 0.055),
                                center + Vector3.new(0, cover.h * 0.08 + vent * 0.22, z),
                                BELT, Enum.Material.SmoothPlastic)
                        end
                    end
                end
            end
        end
    end

    hall.Parent = Workspace
    model = hall
end

return SortingBay
