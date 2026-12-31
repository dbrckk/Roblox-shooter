-- IRON YARD / Blender-MCP: run manually in Roblox Studio Command Bar (server).
-- Import the approved Model asset first using Toolbox / Asset Manager if LoadAsset is restricted.
-- No DataStore, network calls, or game publishing. Re-running replaces only our preview model.
local InsertService = game:GetService("InsertService")
local Workspace = game:GetService("Workspace")
local ASSET_ID = 83859410103335
local PREVIEW_NAME = "IY_IndustrialCoverA_Preview"
local TARGET_CFRAME = CFrame.new(0, 3, 0) -- Change to an unobstructed location in a local test copy.
local previous = Workspace:FindFirstChild(PREVIEW_NAME)
local ok, container = pcall(function() return InsertService:LoadAsset(ASSET_ID) end)
if not ok or not container then
    warn("[IRON YARD] LoadAsset denied or failed. Import asset "..ASSET_ID.." manually in Studio, then position it in a test place. Details: "..tostring(container))
    return
end
local model = container:FindFirstChildWhichIsA("Model") or container
local parts = {}
for _, node in ipairs(model:GetDescendants()) do
    if node:IsA("BasePart") then table.insert(parts, node) end
end
if #parts == 0 then
    warn("[IRON YARD] Imported asset contains no BaseParts; nothing placed")
    container:Destroy()
    return
end
-- Treat the asset as static cover; review collision fidelity in Studio before using in live combat.
for _, part in ipairs(parts) do
    part.Anchored = true
    part.CanTouch = false
    part.CanQuery = true
    part.CanCollide = true
end
model.Name = PREVIEW_NAME
model.Parent = Workspace
model:PivotTo(TARGET_CFRAME)
if previous then previous:Destroy() end
if container ~= model then container:Destroy() end
print(("[IRON YARD] Preview loaded: asset=%d parts=%d pivot=%s. Verify scale, cover height, collision and line of sight before publishing."):format(ASSET_ID, #parts, tostring(model:GetPivot().Position)))
