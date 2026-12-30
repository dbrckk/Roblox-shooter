-- IRON YARD / Blender-MCP asset bridge.
-- Authoritative collision, navigation, and bullet raycasts remain in MapService.
-- If Roblox asset loading is unavailable, the caller retains native cover art.
local InsertService = game:GetService("InsertService")

local BlenderCoverAsset = {}
local ASSET_ID = 83859410103335
local cachedTemplate = nil
local attempted = false

local function template()
    if attempted then return cachedTemplate end
    attempted = true
    local ok, container = pcall(function()
        return InsertService:LoadAsset(ASSET_ID)
    end)
    if not ok or not container then
        warn("[IRON YARD] Blender cover unavailable; native art fallback")
        return nil
    end
    local model = container:FindFirstChildWhichIsA("Model", true)
    if not model then
        container:Destroy()
        warn("[IRON YARD] Blender cover has no Model; native art fallback")
        return nil
    end
    model.Parent = nil
    container:Destroy()
    cachedTemplate = model
    return cachedTemplate
end

function BlenderCoverAsset.decorate(folder, collider)
    local source = template()
    if not source then return false end
    local clone = source:Clone()
    clone.Name = collider.Name .. " / Blender Cover A"
    local parts = 0
    for _, descendant in ipairs(clone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = false
            descendant.CanTouch = false
            descendant.CanQuery = false
            descendant.CastShadow = true
            descendant:SetAttribute("NeonArtTier", "Core")
            parts += 1
        elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
            descendant:Destroy()
        end
    end
    if parts == 0 then clone:Destroy(); return false end
    local _, size = clone:GetBoundingBox()
    if size.X <= 0 or size.Y <= 0 or size.Z <= 0 then
        clone:Destroy()
        return false
    end
    -- Uniform scaling avoids distorting authored Blender geometry.
    local scale = math.min(collider.Size.X / size.X, collider.Size.Y / size.Y, collider.Size.Z / size.Z)
    if scale <= 0 or scale ~= scale then clone:Destroy(); return false end
    clone:ScaleTo(scale)
    local pivot = clone:GetPivot()
    local boxCf = select(1, clone:GetBoundingBox())
    clone:PivotTo(collider.CFrame * boxCf:Inverse() * pivot)
    clone.Parent = folder
    return true
end

return BlenderCoverAsset
