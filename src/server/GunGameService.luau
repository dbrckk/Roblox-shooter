-- IRON YARD / Gun Game stages. No weapon or damage authority here: the
-- MatchService applies the forced weapon through WeaponService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunGame = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GunGame"))
local GunGameService = {}
local states = {}
local winner = 0

function GunGameService.reset()
    table.clear(states)
    winner = 0
end

function GunGameService.join(player)
    if not player or not player:IsA("Player") then return end
    local state = GunGame.newState()
    states[player] = state
    player:SetAttribute("IronYardGunGameStage", GunGame.label(state.stage))
    player:SetAttribute("IronYardGunGameWeapon", GunGame.stageWeapon(state.stage))
end

function GunGameService.leave(player)
    states[player] = nil
end

function GunGameService.recordElimination(player, weaponId)
    local state = states[player]
    if not state or winner ~= 0 or state.complete then return nil end
    local nextState, outcome = GunGame.advance(state, weaponId)
    if not outcome.advanced then return nil end
    states[player] = nextState
    player:SetAttribute("IronYardGunGameStage", GunGame.label(nextState.stage))
    if outcome.complete then
        winner = player.UserId
        player:SetAttribute("IronYardGunGameWeapon", nil)
        return { complete = true, stage = nextState.stage }
    end
    player:SetAttribute("IronYardGunGameWeapon", outcome.weaponId)
    return { complete = false, stage = nextState.stage, weaponId = outcome.weaponId }
end

function GunGameService.winnerUserId() return winner end
function GunGameService.stageOf(player) return states[player] and states[player].stage or nil end

return GunGameService
