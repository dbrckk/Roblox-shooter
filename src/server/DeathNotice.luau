-- Presentation-only player defeat attribution, written after lethal server damage.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local DeathNotice = {}

local function validPosition(value)
    if typeof(value) ~= "Vector3" then return nil end
    local x, y, z = value.X, value.Y, value.Z
    if x ~= x or y ~= y or z ~= z then return nil end
    if math.abs(x) == math.huge or math.abs(y) == math.huge or math.abs(z) == math.huge then
        return nil
    end
    if value.Magnitude > 100000 then return nil end
    return value
end

-- attackerPosition is a server-observed snapshot used only by the local
-- killcam. It never changes damage, score or the victim's respawn rules.
function DeathNotice.record(targetCharacter, attackerName, weaponId, headshot, attackerPosition)
    if typeof(targetCharacter) ~= "Instance" or not targetCharacter:IsA("Model") then return end
    if not Players:GetPlayerFromCharacter(targetCharacter) then return end
    if typeof(attackerName) ~= "string" or typeof(weaponId) ~= "string" then return end

    targetCharacter:SetAttribute("IronYardDefeatAttacker", string.sub(attackerName, 1, 60))
    targetCharacter:SetAttribute("IronYardDefeatWeapon", string.sub(weaponId, 1, 40))
    targetCharacter:SetAttribute("IronYardDefeatHeadshot", headshot == true)
    targetCharacter:SetAttribute("IronYardDefeatAt", Workspace:GetServerTimeNow())
    local position = validPosition(attackerPosition)
    targetCharacter:SetAttribute("IronYardDefeatPosition", position)
end

return DeathNotice
