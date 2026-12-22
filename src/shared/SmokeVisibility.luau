-- Common world-space volume for perception and camera feedback.
local Smoke = { RADIUS=10, SECONDS=5, TAG="IronYardSmokeVolume" }
local function dot(a,b)
    return a.X*b.X+a.Y*b.Y+a.Z*b.Z
end

function Smoke.crosses(origin,delta,center)
    local relative=center-origin
    local lengthSquared=dot(delta,delta)
    local t=lengthSquared>0 and math.clamp(dot(relative,delta)/lengthSquared,0,1) or 0
    local offset=relative-delta*t
    return dot(offset,offset)<Smoke.RADIUS*Smoke.RADIUS
end

-- Smooth interior edge. Overlapping clouds use the strongest veil, never a stack.
function Smoke.opacity(eye,center)
    local offset=eye-center
    local d2=dot(offset,offset)
    if d2>=Smoke.RADIUS*Smoke.RADIUS then return 0 end
    local depth=math.min(1,(Smoke.RADIUS-math.sqrt(d2))/1.4)
    return 0.96*depth*depth*(3-2*depth)
end
return Smoke
