-- IRON YARD / public ranked top per season. Server only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local League = require(Shared:WaitForChild("League"))
local LeaderboardPolicy = require(Shared:WaitForChild("LeaderboardPolicy"))
local RemoteGuard = require(script.Parent:WaitForChild("RemoteGuard"))
local LeaderboardService = {}
local ordered
local lastPublish = {}
local nameCache = {}
local PUBLISH_INTERVAL = 30

function LeaderboardService.publish(userId, data)
    if not ordered then return end
    local now = os.time()
    if not LeaderboardPolicy.canPublish(data, League.season(now)) then return end
    if now - (lastPublish[userId] or 0) < PUBLISH_INTERVAL then return end
    lastPublish[userId] = now
    task.spawn(function()
        local ok, err = pcall(function() ordered:SetAsync(tostring(userId), math.floor(data.elo)) end)
        if not ok then warn("[IRON YARD] Leaderboard publish failed: " .. tostring(err)) end
    end)
end

local function resolveName(userId)
    local cached = nameCache[userId]
    if cached then return cached end
    local ok, name = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
    local label = LeaderboardPolicy.displayName(ok and name or nil, userId)
    nameCache[userId] = label
    return label
end

function LeaderboardService.query(limit)
    if not ordered then return {} end
    local max = math.clamp(tonumber(limit) or 10, 1, LeaderboardPolicy.MAX_ENTRIES)
    local ok, pages = pcall(function() return ordered:GetSortedAsync(false, max) end)
    if not ok then return {} end
    local okPage, items = pcall(function() return pages:GetCurrentPage() end)
    if not okPage or type(items) ~= "table" then return {} end
    local entries = {}
    for _, item in ipairs(items) do
        local userId = tonumber(item.key)
        if userId then table.insert(entries, { userId = userId, value = item.value }) end
    end
    local rows = LeaderboardPolicy.format(entries, max)
    for _, row in ipairs(rows) do row.name = resolveName(row.userId) end
    return rows
end

function LeaderboardService.start()
    if ordered then return end
    if RunService:IsStudio() and game.GameId == 0 then return end
    local scope = "season_" .. League.season(os.time())
    local ok, result = pcall(function()
        return DataStoreService:GetOrderedDataStore("IronYardLeagueTopV1", scope)
    end)
    if not ok then
        warn("[IRON YARD] Leaderboard store unavailable: " .. tostring(result))
        return
    end
    ordered = result
    local remote = Instance.new("RemoteFunction")
    remote.Name = "IronYardLeaderboard"
    remote.OnServerInvoke = function(player, limit)
        if not RemoteGuard.allow(player, "Leaderboard") then return {} end
        return LeaderboardService.query(limit)
    end
    remote.Parent = ReplicatedStorage
end

return LeaderboardService
