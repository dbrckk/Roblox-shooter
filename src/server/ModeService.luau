-- IRON YARD / public mode request bridge. Owns the remote so MatchService
-- keeps no network creation of its own; the handler is installed by MatchService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModeCatalog = require(Shared:WaitForChild("ModeCatalog"))
local RemoteGuard = require(script.Parent:WaitForChild("RemoteGuard"))
local ModeService = {}
local handler = nil

function ModeService.setHandler(fn)
    handler = type(fn) == "function" and fn or nil
end

function ModeService.start()
    local remote = Instance.new("RemoteFunction")
    remote.Name = "IronYardRequestMode"
    remote.OnServerInvoke = function(player, requested)
        if not RemoteGuard.allow(player, "ModeRequest") then return "RATE" end
        if typeof(requested) ~= "string" or not ModeCatalog.isPublic(requested) then return "INVALID" end
        if not handler then return "INVALID" end
        return handler(player, requested)
    end
    remote.Parent = ReplicatedStorage
end

return ModeService
