-- IRON YARD / pure native material selection for the chassis variant
-- fallbacks (VectorSMG, Marksman, Revolver). No Roblox API.
local Finish = {}
local SOFT = {
    Grip = true,
    Stock = true,
    CheekRest = true,
    EjectionPort = true,
    BoltInset = true,
    Flute = true,
}

function Finish.isSoft(partName)
    return type(partName) == "string" and SOFT[partName] == true
end

function Finish.materialFor(partName)
    if Finish.isSoft(partName) then return "SmoothPlastic" end
    return "Metal"
end

return Finish
