-- IRON YARD / Blender-MCP telemetry: opt-in, server-only, no player data.
-- Requires HttpService enabled and ServerStorage attributes:
-- IYTelemetryEndpoint = HTTPS URL ending /v1/blender-cover
-- IYTelemetrySecret = dedicated shared secret, NEVER Roblox Open Cloud API key.
-- Do not put credentials in source control or ReplicatedStorage.
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local endpoint = ServerStorage:GetAttribute("IYTelemetryEndpoint")
local secret = ServerStorage:GetAttribute("IYTelemetrySecret")
if type(endpoint) ~= "string" or not endpoint:match("^https://") or
    type(secret) ~= "string" or #secret < 32 then
    warn("[IRON YARD] Blender telemetry disabled (no secure endpoint or secret)")
    return
end
local bridge = ServerScriptService:FindFirstChild("BlenderCoverAsset", true)
if not bridge or not bridge:IsA("ModuleScript") then
    warn("[IRON YARD] Blender telemetry disabled (bridge missing)")
    return
end
local ok, module = pcall(require, bridge)
if not ok or type(module.status) ~= "function" then
    warn("[IRON YARD] Blender telemetry disabled (status unavailable)")
    return
end
local function emit()
    local success, status = pcall(module.status)
    if not success or type(status) ~= "table" then return end
    status.placeId = game.PlaceId
    status.jobId = game.JobId
    local encoded = HttpService:JSONEncode(status)
    local sent, response = pcall(function()
        return HttpService:RequestAsync({
            Url = endpoint,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["Authorization"] = "Bearer " .. secret,
            },
            Body = encoded,
        })
    end)
    if not sent or not response.Success then
        warn("[IRON YARD] Blender telemetry delivery failed")
    end
end
-- Wait for initial arena construction; send a single snapshot, no background polling.
task.delay(30, emit)
