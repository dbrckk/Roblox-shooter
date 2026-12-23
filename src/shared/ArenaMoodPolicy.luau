-- IRON YARD / pure per-arena lighting and atmosphere offsets.
-- Applied on top of the preset pipeline; never touches gameplay geometry.
local Mood = {}

local PROFILES = {
    YARD = { exposure = 0.00, saturation = 1.00, density = 1.00, haze = 0.00 },
    SORTING = { exposure = 0.04, saturation = 0.95, density = 1.08, haze = 0.02 },
    FOUNDRY = { exposure = -0.04, saturation = 1.06, density = 1.16, haze = 0.06 },
    SKY = { exposure = 0.08, saturation = 1.04, density = 0.88, haze = -0.02 },
    DOCK = { exposure = 0.02, saturation = 0.98, density = 1.12, haze = 0.04 },
}

function Mood.get(arena)
    if type(arena) ~= "string" then return PROFILES.YARD end
    return PROFILES[arena] or PROFILES.YARD
end

function Mood.apply(pipeline, arena)
    if type(pipeline) ~= "table" then return nil end
    local mood = Mood.get(arena)
    return {
        exposure = (pipeline.exposure or 0) + mood.exposure,
        saturation = (pipeline.saturation or 1) * mood.saturation,
        density = (pipeline.atmosphereDensity or 0) * mood.density,
        haze = (pipeline.atmosphereHaze or 0) + mood.haze,
    }
end

return Mood
