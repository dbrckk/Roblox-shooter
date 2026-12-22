-- IRON YARD / pure elimination-camera policy.
-- The server publishes one attacker snapshot on the victim character; this
-- module only validates and shapes the local camera move. No gameplay state.
local KillcamPolicy = {}

KillcamPolicy.DURATION = 1.6
KillcamPolicy.APPROACH = 0.35
KillcamPolicy.MIN_DISTANCE = 1
KillcamPolicy.MAX_DISTANCE = 300
KillcamPolicy.PULLBACK = 4
KillcamPolicy.HEIGHT = 1.4

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- Accepts either {x=,y=,z=} or {x,y,z} style tables so the policy stays
-- independent from the engine's native point type.
function KillcamPolicy.point(value)
    if type(value) ~= "table" then return nil end
    local x = value.x or value[1]
    local y = value.y or value[2]
    local z = value.z or value[3]
    if not finite(x) or not finite(y) or not finite(z) then return nil end
    local magnitude = math.sqrt(x * x + y * y + z * z)
    if magnitude > 100000 then return nil end
    return { x = x, y = y, z = z }
end

function KillcamPolicy.distance(from, to)
    local a, b = KillcamPolicy.point(from), KillcamPolicy.point(to)
    if not a or not b then return nil end
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function KillcamPolicy.shouldPlay(state)
    if type(state) ~= "table" then return false end
    if state.dead ~= true or state.spectating == true or state.practice == true then
        return false
    end
    if type(state.phase) == "string" and state.phase ~= "LIVE" then return false end
    local distance = KillcamPolicy.distance(state.victim, state.attacker)
    if not distance or distance < KillcamPolicy.MIN_DISTANCE
        or distance > KillcamPolicy.MAX_DISTANCE then
        return false
    end
    return true
end

-- Zero to one ease over the first third of the shot; the rest holds the
-- framed attacker. Reduced motion locks straight to the final framing.
function KillcamPolicy.blend(progress, reducedMotion)
    if reducedMotion == true then return 1 end
    if not finite(progress) then return 0 end
    local t = math.clamp(progress, 0, 1)
    local approach = KillcamPolicy.APPROACH
    if t >= approach then return 1 end
    local eased = t / approach
    return eased * eased * (3 - 2 * eased)
end

-- Camera eye sits behind the victim, raised slightly, and looks at the
-- attacker snapshot. Distances are bounded so a teleport or corrupt value
-- cannot yank the camera out of the map.
function KillcamPolicy.shot(victim, attacker)
    local from, to = KillcamPolicy.point(victim), KillcamPolicy.point(attacker)
    if not from or not to then return nil end
    local distance = KillcamPolicy.distance(from, to)
    if not distance or distance < 0.001 then return nil end
    local dx, dz = to.x - from.x, to.z - from.z
    local flat = math.sqrt(dx * dx + dz * dz)
    if flat < 0.001 then
        -- Attacker directly above/below: fall back to the victim's facing -Z.
        dx, dz, flat = 0, -1, 1
    end
    local pullback = math.clamp(KillcamPolicy.PULLBACK, 2.5, 6)
    local position = {
        x = from.x - dx / flat * pullback,
        y = from.y + KillcamPolicy.HEIGHT,
        z = from.z - dz / flat * pullback,
    }
    local look = { x = to.x, y = to.y + 0.6, z = to.z }
    return {
        position = position,
        look = look,
        distance = distance,
    }
end

return KillcamPolicy
