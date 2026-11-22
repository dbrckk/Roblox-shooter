-- Server-local bout measurements for the existing private PERF session.
local Diagnostics = {}
local HISTORY_LIMIT = 24
local enabled = false
local current = nil
local history = {}

local function validTime(now)
    return type(now) == "number" and now >= 0 and now < math.huge
end

function Diagnostics.cancel()
    current = nil
end

function Diagnostics.enable(value)
    enabled = value == true
    Diagnostics.cancel()
    table.clear(history)
end

function Diagnostics.enabled()
    return enabled
end

function Diagnostics.hasBout()
    return current ~= nil
end

function Diagnostics.open(info, now)
    if not enabled or not validTime(now) then return false end
    current = {
        started = now, series = info.series, bout = info.bout,
        arena = info.arena, size = info.size, pads = table.clone(info.pads),
        firstHitSeconds = nil, lastKillWeapon = {},
    }
    return true
end

function Diagnostics.hit(side, weaponId, killed, now)
    if not current or (side ~= "A" and side ~= "B") or not validTime(now)
        or now < current.started then return false end
    if not current.firstHitSeconds then current.firstHitSeconds = now - current.started end
    if killed == true then current.lastKillWeapon[side] = weaponId end
    return true
end

function Diagnostics.finish(winner, reason, now)
    local bout = current
    current = nil
    if not bout or not validTime(now) or now < bout.started then return false end
    local winnerPads = {}
    if winner == "A" or winner == "B" then
        for index = winner == "A" and 1 or 2, bout.size, 2 do
            local pad = bout.pads[index]
            if pad and pad > 0 then table.insert(winnerPads, pad) end
        end
    end
    if #history == HISTORY_LIMIT then table.remove(history, 1) end
    table.insert(history, {
        series = bout.series, bout = bout.bout, arena = bout.arena, size = bout.size,
        seconds = now - bout.started, firstHitSeconds = bout.firstHitSeconds,
        winner = winner, reason = reason, winnerPads = winnerPads,
        weapon = reason == "ELIMINATION" and bout.lastKillWeapon[winner] or nil,
    })
    return true
end

function Diagnostics.snapshot()
    if not enabled then return nil end
    return table.clone(history)
end

return Diagnostics
