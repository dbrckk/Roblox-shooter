-- IRON YARD / pure render pipeline profiles. No Roblox APIs.
local Policy = { version = 1 }
Policy.SKY_FACES = {
    "rbxasset://textures/sky/sky512_bk.tex",
    "rbxasset://textures/sky/sky512_dn.tex",
    "rbxasset://textures/sky/sky512_ft.tex",
    "rbxasset://textures/sky/sky512_lf.tex",
    "rbxasset://textures/sky/sky512_rt.tex",
    "rbxasset://textures/sky/sky512_up.tex",
}
local PROFILES = {
    ["ECO|false"] = {
        bloomEnabled = false, bloomIntensity = 0, bloomSize = 8, bloomThreshold = 1.9,
        brightness = 0.015, contrast = 0.05, saturation = -0.04, exposure = 0.08,
        atmosphereDensity = 0.075, atmosphereHaze = 0.24, atmosphereGlare = 0,
        environmentDiffuse = 0.45, environmentSpecular = 0.25, shadowSoftness = 0.25,
        contactShadows = 0, sunRays = false, depthOfField = false,
    },
    ["BALANCED|false"] = {
        bloomEnabled = true, bloomIntensity = 0.04, bloomSize = 10, bloomThreshold = 1.75,
        brightness = 0.008, contrast = 0.075, saturation = -0.02, exposure = 0.045,
        atmosphereDensity = 0.115, atmosphereHaze = 0.34, atmosphereGlare = 0.02,
        environmentDiffuse = 0.68, environmentSpecular = 0.55, shadowSoftness = 0.32,
        contactShadows = 4, sunRays = false, depthOfField = false,
    },
    ["QUALITY|false"] = {
        bloomEnabled = true, bloomIntensity = 0.09, bloomSize = 16, bloomThreshold = 1.55,
        brightness = 0.005, contrast = 0.085, saturation = -0.015, exposure = 0.035,
        atmosphereDensity = 0.13, atmosphereHaze = 0.38, atmosphereGlare = 0.025,
        environmentDiffuse = 0.78, environmentSpecular = 0.85, shadowSoftness = 0.36,
        contactShadows = 6, sunRays = true, depthOfField = true,
    },
    ["BALANCED|true"] = {
        bloomEnabled = false, bloomIntensity = 0, bloomSize = 8, bloomThreshold = 1.85,
        brightness = 0.015, contrast = 0.055, saturation = -0.02, exposure = 0.06,
        atmosphereDensity = 0.095, atmosphereHaze = 0.29, atmosphereGlare = 0.01,
        environmentDiffuse = 0.55, environmentSpecular = 0.4, shadowSoftness = 0.28,
        contactShadows = 2, sunRays = false, depthOfField = false,
    },
    ["QUALITY|true"] = {
        bloomEnabled = false, bloomIntensity = 0, bloomSize = 8, bloomThreshold = 1.9,
        brightness = 0.01, contrast = 0.065, saturation = -0.018, exposure = 0.045,
        atmosphereDensity = 0.115, atmosphereHaze = 0.32, atmosphereGlare = 0.02,
        environmentDiffuse = 0.62, environmentSpecular = 0.5, shadowSoftness = 0.3,
        contactShadows = 2, sunRays = false, depthOfField = false,
    },
}
local function clean(preset)
    if preset == "ECO" then return "ECO" end
    if preset == "QUALITY" then return "QUALITY" end
    return "BALANCED"
end
function Policy.get(preset, isTouch)
    local name = clean(preset)
    local key = name == "ECO" and "ECO|false" or (name .. "|" .. tostring(isTouch == true))
    local profile = PROFILES[key]
    local copy = {}
    for k, v in pairs(profile) do copy[k] = v end
    return copy
end
function Policy.skybox()
    local copy = {}
    for i, face in ipairs(Policy.SKY_FACES) do copy[i] = face end
    return copy
end
function Policy.clamp(preset, isTouch) return Policy.get(preset, isTouch) end
return Policy
