-- IRON YARD / pure, bounded 1v1 public score and result readout.
-- Never uses local predicted shots or raw/unverified client scores.
local Readout = {}
local REASONS = {
    ELIMINATION = "ELIMINATION",
    DOUBLE_KO = "DOUBLE KO",
    SURVIVORS = "TIME · SURVIVORS",
    HEALTH = "TIME · HEALTH",
    HEALTH_TIE = "TIME · TIED HEALTH",
}
local function validId(n)
    return type(n) == "number" and n == n and n ~= 0
        and math.abs(n) < math.huge and n % 1 == 0
end
local function score(n)
    if type(n) ~= "number" or n ~= n or n < 0 or n > 5
        or n % 1 ~= 0 then return nil end
    return n
end
function Readout.sideIn(world, userId)
    if not validId(userId) then return nil end
    if userId == world:GetAttribute("IronYardDuelPlayerA")
        or userId == world:GetAttribute("IronYardDuelPlayerA2") then return "A" end
    if userId == world:GetAttribute("IronYardDuelPlayerB")
        or userId == world:GetAttribute("IronYardDuelPlayerB2") then return "B" end
    return nil
end

function Readout.scores(userId, aId, bId, aWins, bWins)
    if not validId(userId) or not validId(aId) or not validId(bId)
        or aId == bId then return nil end
    local a,b = score(aWins), score(bWins)
    if a == nil or b == nil then return nil end
    if userId == aId then return a,b end
    if userId == bId then return b,a end
    return nil
end
function Readout.boutLabel(result, userId, aId, bId)
    if not validId(userId) or not validId(aId)
        or not validId(bId) or aId == bId then return nil end
    if userId ~= aId and userId ~= bId then return nil end
    if result == "DRAW" then return "ROUND DRAW" end
    if result ~= "A" and result ~= "B" then return nil end
    local winningId = result == "A" and aId or bId
    return userId == winningId and "ROUND WON" or "ROUND LOST"
end

function Readout.reasonLabel(snapshot, result, epoch)
    if type(snapshot) ~= "string" or type(epoch) ~= "number" or epoch <= 0 then return nil end
    local generation, verdict, reason = snapshot:match("^(%d+)/(%u+)/([%u_]+)$")
    if tonumber(generation) == epoch and verdict == result then return REASONS[reason] end
    return nil
end

return Readout
