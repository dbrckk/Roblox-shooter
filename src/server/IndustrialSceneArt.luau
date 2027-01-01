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
    folder:SetAttribute("PlacedCount",placed)
    folder:SetAttribute("CandidateCount",#candidates)
    folder:SetAttribute("RejectedCount",rejected)
    folder:SetAttribute("PlacementSchema",2)
    if placed == 0 and #candidates > 0 then
        warn("[IRON YARD] V2 facade placement unavailable; native art retained")
    end
end
return Art
