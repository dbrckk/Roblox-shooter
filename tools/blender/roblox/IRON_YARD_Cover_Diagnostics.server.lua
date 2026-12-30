-- IRON YARD / Blender-MCP: paste into Studio Server Command Bar during Play.
-- Read-only inspection: does not insert assets, alter collision, or publish the game.
local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")
local ASSET_ID = 83859410103335
local targetName = "COVER / movable roadblock 1"
local bridge = ServerScriptService:FindFirstChild("BlenderCoverAsset", true)
local status
if bridge and bridge:IsA("ModuleScript") then
    local ok, module = pcall(require, bridge)
    if ok and type(module.status) == "function" then
        local worked, result = pcall(module.status)
        if worked then status = result end
    end
end
local collider
local decorations = {}
for _, instance in ipairs(Workspace:GetDescendants()) do
    if instance:IsA("BasePart") and instance.Name == targetName then
        collider = instance
    elseif instance:IsA("Model") and instance.Name == targetName .. " / Blender Cover A" then
        table.insert(decorations, instance)
    end
end
local report = {
    assetId = ASSET_ID,
    bridgePresent = bridge ~= nil,
    bridgeStatus = status or "unavailable",
    targetColliderPresent = collider ~= nil,
    targetColliderCollision = collider and collider.CanCollide or nil,
    visualInstances = #decorations,
    visualPartCount = 0,
    visualCollisionViolations = 0,
    visualScriptViolations = 0,
    boundsFit = "not_checked",
}
for _, model in ipairs(decorations) do
    for _, node in ipairs(model:GetDescendants()) do
        if node:IsA("BasePart") then
            report.visualPartCount += 1
            if node.CanCollide or node.CanTouch or node.CanQuery or not node.Anchored then
                report.visualCollisionViolations += 1
            end
        elseif node:IsA("Script") or node:IsA("LocalScript") then
            report.visualScriptViolations += 1
        end
    end
    if collider then
        local _, bounds = model:GetBoundingBox()
        local limit = collider.Size
        report.boundsFit = bounds.X <= limit.Magnitude * 1.1 and bounds.Y <= limit.Magnitude * 1.1 and bounds.Z <= limit.Magnitude * 1.1
    end
end
print("[IRON YARD] Blender cover diagnostic report")
for key, value in pairs(report) do
    if type(value) == "table" then
        for nestedKey, nestedValue in pairs(value) do
            print("  " .. key .. "." .. tostring(nestedKey) .. ": " .. tostring(nestedValue))
        end
    else
        print("  " .. key .. ": " .. tostring(value))
    end
end
if report.visualInstances ~= 1 or report.visualPartCount == 0 then
    warn("[IRON YARD] Blender cover not visually verified in this running place")
end
if report.visualCollisionViolations > 0 or report.visualScriptViolations > 0 then
    warn("[IRON YARD] Blender cover safety violations detected")
end
