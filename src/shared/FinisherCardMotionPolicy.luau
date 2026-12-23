-- IRON YARD / pure motion plan for the winner finisher card.
-- Respects reduced motion without depending on Roblox APIs.
local Policy = {}

local NORMAL = { duration = 0.25, rise = 0.02, holdSeconds = 2.4 }
local REDUCED = { duration = 0.01, rise = 0, holdSeconds = 2.0 }

function Policy.plan(reducedMotion)
    if reducedMotion == true then return REDUCED end
    return NORMAL
end

return Policy
