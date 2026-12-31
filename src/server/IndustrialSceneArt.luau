-- Only dress explicitly named solid colliders; never add gameplay geometry.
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
            local asset
            if part.Name:match("^CONTAINER / %-?%d+:%-?%d+$") then
                asset = Registry.iy_v2_container
            elseif part.Name:match("^INDUSTRIAL / pallet stack %d+$") then
                asset = Registry.iy_v2_crate
            end
            if asset then table.insert(candidates,{part=part,asset=asset}) end
        end
    end
    table.sort(candidates,function(a,b) return a.part.Name < b.part.Name end)
    local placed = 0
    for _, candidate in ipairs(candidates) do
        if placed >= MAX_PLACEMENTS then break end
        -- Loader rejects incompatible proportions. Native visuals stay visible.
        if Loader.decorate(folder,candidate.part,candidate.asset) then placed += 1 end
    end
    folder:SetAttribute("PlacedCount",placed)
    folder:SetAttribute("CandidateCount",#candidates)
end
return Art
