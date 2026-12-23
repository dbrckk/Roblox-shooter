-- IRON YARD / Gun Game ladder. Pure rules; the server owns every shot.
local GunGame = {}
GunGame.LADDER = { "Pistol", "VectorSMG", "Shotgun", "Marksman", "AssaultRifle", "Sniper", "Knife" }
GunGame.WIN_STAGE = #GunGame.LADDER

function GunGame.stageWeapon(stage)
    if type(stage) ~= "number" or stage ~= stage then return nil end
    stage = math.clamp(math.floor(stage), 1, GunGame.WIN_STAGE)
    return GunGame.LADDER[stage]
end

function GunGame.newState() return { stage = 1, complete = false } end

-- Only an elimination with the weapon required by the current stage counts.
function GunGame.advance(state, weaponId)
    if type(state) ~= "table" or type(state.stage) ~= "number" then
        return state, { advanced = false, complete = false }
    end
    if state.complete then return state, { advanced = false, complete = true } end
    local stage = math.clamp(math.floor(state.stage), 1, GunGame.WIN_STAGE)
    if weaponId ~= GunGame.LADDER[stage] then
        return state, { advanced = false, complete = false }
    end
    local nextState = { stage = stage, complete = false }
    local outcome = { advanced = true, complete = false, stage = stage }
    if stage >= GunGame.WIN_STAGE then
        nextState.complete = true
        outcome.complete = true
    else
        nextState.stage = stage + 1
        outcome.stage = nextState.stage
        outcome.weaponId = GunGame.LADDER[nextState.stage]
    end
    return nextState, outcome
end

function GunGame.label(stage)
    local value = tonumber(stage) or 1
    return string.format("%d/%d", math.clamp(math.floor(value), 1, GunGame.WIN_STAGE), GunGame.WIN_STAGE)
end

return GunGame
