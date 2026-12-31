-- IRON YARD / Roblox Studio: server-side cover placement helper.
-- Require this ModuleScript from ServerScriptService and call .spawn(CFrame.new(...)).
-- The mesh is an approved Roblox asset owned by user 9774173158.
local InsertService = game:GetService("InsertService")

local Cover = {}
Cover.ASSET_ID = 83859410103335

local function configureParts(root)
    for _, item in root:GetDescendants() do
        if item:IsA("BasePart") then
            item.Anchored = true
            item.CanCollide = false -- stable proxy provides gameplay collision
            item.CanTouch = false
            item.CanQuery = false
            item.CastShadow = true
        end
    end
end

function Cover.spawn(pivot, parent)
    assert(typeof(pivot) == "CFrame", "pivot must be a CFrame")
    parent = parent or workspace
    local ok, loaded = pcall(InsertService.LoadAsset, InsertService, Cover.ASSET_ID)
    if not ok or not loaded then
        warn("[IRON YARD] Unable to load industrial cover asset: " .. tostring(loaded))
        return nil
    end
    local model = Instance.new("Model")
    model.Name = "IY_IndustrialCover_A"
    for _, child in loaded:GetChildren() do
        child.Parent = model
    end
    loaded:Destroy()
    configureParts(model)
    model.Parent = parent
    model:PivotTo(pivot)

    -- Dimensions match Blender manifest: 3 x 0.65 x 1.29 meters.
    -- Roblox import scale must be verified in Studio before using this as live cover.
    local collider = Instance.new("Part")
    collider.Name = "CoverCollision"
    collider.Size = Vector3.new(3, 1.29, 0.65)
    collider.Transparency = 1
    collider.Anchored = true
    collider.CanCollide = true
    collider.CanQuery = true
    collider.CanTouch = false
    collider.CFrame = pivot * CFrame.new(0, 0.645, 0)
    collider.Parent = model
    return model
end

return Cover
