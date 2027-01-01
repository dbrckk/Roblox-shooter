-- V2 visual bridge. Caller owns gameplay collision and native fallback.
local InsertService = game:GetService("InsertService")
local Loader = {}
local cache = {}
local MAX_PARTS = 128
local MAX_FOLDER_PARTS = 768
local RETRY_SECONDS = 60

local function template(assetId)
    local entry = cache[assetId]
    if entry then
        if entry.model then return entry.model end
        if entry.loading or os.clock() < entry.retryAt then return nil end
    end
    entry = {loading = true, retryAt = math.huge}
    cache[assetId] = entry
    local container
    local result
    local ok, model = pcall(function()
        container = InsertService:LoadAsset(assetId)
        result = Instance.new("Model")
        result.Name = "IndustrialVisual"
        local count = 0
        -- Copy only visual parts; no imported scripts, constraints or prompts.
        for _, part in ipairs(container:GetDescendants()) do
            if part:IsA("BasePart") then
                count += 1
                if count > MAX_PARTS then result:Destroy(); return nil end
                local copy = part:Clone()
                for _, child in ipairs(copy:GetDescendants()) do
                    if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture")) then
                        child:Destroy()
                    end
                end
                copy.Anchored = true
                copy.CanCollide = false
                copy.CanTouch = false
                copy.CanQuery = false
                copy.CastShadow = true
                copy:SetAttribute("NeonArtTier", "Core")
                copy.Parent = result
            end
        end
        if count == 0 then result:Destroy(); return nil end
        return result
    end)
    if container then container:Destroy() end
    if not ok and result then result:Destroy() end
    entry.loading = false
    entry.retryAt = os.clock() + RETRY_SECONDS
    if ok and model then entry.model = model end
    return entry.model
end

function Loader.decorate(folder, collider, asset, options)
    if type(asset) ~= "table" or asset.visualOnly ~= true then return false end
    local id = asset.assetId
    if type(id) ~= "number" or id <= 0 or id % 1 ~= 0 or id >= 2^53 then return false end
    local source = template(id)
    if not source then return false end
    local existing = 0
    for _, item in ipairs(folder:GetDescendants()) do
        if item:IsA("BasePart") then existing += 1 end
    end
    local incoming = #source:GetChildren()
    if existing + incoming > MAX_FOLDER_PARTS then
        folder:SetAttribute("IYBudgetRejected", (folder:GetAttribute("IYBudgetRejected") or 0) + 1)
        return false
    end
    local clone = source:Clone()
    local ok = pcall(function()
        local _, size = clone:GetBoundingBox()
        if math.min(size.X,size.Y,size.Z) <= 0 then error("invalid bounds") end
        local scale = math.min(collider.Size.X/size.X,collider.Size.Y/size.Y,collider.Size.Z/size.Z)
        -- Reject mismatched proportions rather than visually shrinking solid cover.
        local fitted = size * scale
        if fitted.X < collider.Size.X * 0.8 or fitted.Y < collider.Size.Y * 0.8 or fitted.Z < collider.Size.Z * 0.65 then
            error("visual coverage mismatch")
        end
        if scale <= 0 or scale ~= scale or scale == math.huge then error("invalid scale") end
        clone:ScaleTo(clone:GetScale()*scale)
        local box = select(1,clone:GetBoundingBox())
        clone:PivotTo(collider.CFrame*box:Inverse()*clone:GetPivot())
        clone.Name = collider.Name .. " / Industrial V2"
        clone:SetAttribute("IYAssetId",tostring(id))
        clone:SetAttribute("IYVisualOnly",true)
        clone:SetAttribute("IYSource","Blender-MCP")
        clone:SetAttribute("IYCollider",collider.Name)
        if options and options.backdrop == true then
            for _, part in ipairs(clone:GetChildren()) do
                if part:IsA("BasePart") then part.CastShadow = false end
            end
        end
        clone:SetAttribute("IYPartCount",incoming)
        clone.Parent = folder
    end)
    if not ok then clone:Destroy(); return false end
    return true
end
return Loader
