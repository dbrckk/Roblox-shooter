-- Decorative overlays on solid existing volumes. Native geometry remains visible.
local Loader = require(script.Parent.IndustrialAssetLoader)
local Registry = require(script.Parent.IndustrialAssetRegistry)
local Art = {}
local MAX_PLACEMENTS = 8

function Art.build(arena)
    local old = arena:FindFirstChild("IndustrialV2SceneArt")
    if old then old:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "IndustrialV2SceneArt"
    folder.Parent = arena
    local candidates = {}
    for _, part in ipairs(arena:GetChildren()) do
        if part:IsA("BasePart") and part.Anchored and part.CanCollide and part.Transparency < 1 then
            if part.Name:match("^CONTAINER / %-?%d+:%-?%d+$") then
                table.insert(candidates,part)
            end
        end
    end
    table.sort(candidates,function(a,b) return a.Name < b.Name end)
    local placed = 0
    local rejected = 0
    for _, part in ipairs(candidates) do
        if placed >= MAX_PLACEMENTS then break end
        -- Thin facade panel on the front face; no solid collision replacement.
        local proxy = Instance.new("Part")
        proxy.Name = part.Name .. " / facade overlay"
        proxy.Size = Vector3.new(12,12,1.58)
        proxy.CFrame = part.CFrame * CFrame.new(0,0,-part.Size.Z/2-0.79) * CFrame.Angles(0,math.pi,0)
        local ok = Loader.decorate(folder,proxy,Registry.iy_v2_facade)
        proxy:Destroy()
        if ok then placed += 1 else rejected += 1 end
    end
    -- Skyline details above the perimeter, outside reachable combat space.
    local skylinePlaced = 0
    local skylineRejected = 0
    local boundaries = {}
    for _, wall in ipairs(arena:GetChildren()) do
        if wall:IsA("BasePart") and wall.Anchored and wall.CanCollide
            and wall.Name:match("^BOUNDARY / north%-south %-?%d+$")
            and wall.Size.X >= 300 and wall.Size.Y >= 38 then
            table.insert(boundaries,wall)
        end
    end
    table.sort(boundaries,function(a,b) return a.Name < b.Name end)
    for _, wall in ipairs(boundaries) do
        for _, spec in ipairs({
            {asset=Registry.iy_v2_gantry,size=Vector3.new(12.8,12.6,2.6),x=-48},
            {asset=Registry.iy_v2_duct,size=Vector3.new(14,5.9,4.7),x=48},
        }) do
            local proxy = Instance.new("Part")
            proxy.Name = wall.Name .. " / skyline " .. tostring(spec.asset.assetId)
            proxy.Size = spec.size
            proxy.CFrame = wall.CFrame * CFrame.new(spec.x,wall.Size.Y/2+spec.size.Y/2,0)
            local ok = Loader.decorate(folder,proxy,spec.asset,{backdrop=true})
            proxy:Destroy()
            if ok then skylinePlaced += 1 else skylineRejected += 1 end
        end
    end
    -- Stacked freight beyond the perimeter: never replace playable cover.
    local freightPlaced = 0
    local freightRejected = 0
    for _, wall in ipairs(boundaries) do
        local outward = wall.Position.Z >= 0 and 1 or -1
        local size = Vector3.new(32.8,20.8,18.56)
        for level = 1, 3 do
            local proxy = Instance.new("Part")
            proxy.Name = wall.Name .. " / exterior freight " .. level
            proxy.Size = size
            proxy.CFrame = CFrame.new(wall.Position.X + 100,
                wall.Position.Y-wall.Size.Y/2+size.Y*(level-0.5),
                wall.Position.Z+outward*(wall.Size.Z/2+size.Z/2+2))
                * CFrame.Angles(0,outward > 0 and math.pi or 0,0)
            local ok = Loader.decorate(folder,proxy,Registry.iy_v2_container,{backdrop=true})
            proxy:Destroy()
            if not ok then
                freightRejected += 1
                break -- Never leave upper freight floating above a failed base.
            end
            freightPlaced += 1
        end
    end
    folder:SetAttribute("FreightPlacedCount",freightPlaced)
    folder:SetAttribute("FreightRejectedCount",freightRejected)
    folder:SetAttribute("SkylinePlacedCount",skylinePlaced)
    folder:SetAttribute("SkylineRejectedCount",skylineRejected)
    folder:SetAttribute("PlacedCount",placed)
    folder:SetAttribute("CandidateCount",#candidates)
    folder:SetAttribute("RejectedCount",rejected)
    folder:SetAttribute("PlacementSchema",4)
    if placed == 0 and #candidates > 0 then
        warn("[IRON YARD] V2 facade placement unavailable; native art retained")
    end
end
return Art
