-- IRON YARD / deterministic local-only combat VFX budget and surface identity.
-- No Roblox instances or services: used by the client and executable in Luau CI.
local Profile = {}

local MATERIALS = {
    Metal = "METAL", DiamondPlate = "METAL", CorrodedMetal = "METAL",
    Foil = "METAL",
    Wood = "WOOD", WoodPlanks = "WOOD",
    Fabric = "SOFT", Leather = "SOFT",
    Glass = "GLASS", Neon = "GLASS", Ice = "GLASS",
    Plastic = "POLYMER", SmoothPlastic = "POLYMER", Rubber = "POLYMER",
    Grass = "EARTH", Ground = "EARTH", Sand = "EARTH",
    Mud = "EARTH", Snow = "EARTH", LeafyGrass = "EARTH",
    Slate = "STONE", Concrete = "STONE", Rock = "STONE",
    Cobblestone = "STONE", Brick = "STONE", Granite = "STONE",
    Marble = "STONE", Basalt = "STONE", Asphalt = "STONE",
}

local SURFACES = {
    METAL = { debris = { 246, 188, 103 }, mark = { 36, 30, 25 },
        sparks = true, glimmer = true, spread = 0.85,
        impactSound = { soundId = "rbxasset://sounds/metal.mp3", playbackSpeed = 1.44, volume = 0.32 },
        markStyle = {widthMin = 0.12, widthMax = 0.19, aspectMin = 0.82,
            aspectMax = 1.10, depth = 0.012, surfaceOffset = 0.023, metallic = true} },
    WOOD = { debris = { 187, 147, 98 }, mark = { 49, 37, 28 },
        sparks = false, glimmer = false, spread = 0.54,
        impactSound = { soundId = "rbxasset://sounds/woodmetal.mp3", playbackSpeed = 1.28, volume = 0.26 },
        markStyle = {widthMin = 0.16, widthMax = 0.29, aspectMin = 1.34,
            aspectMax = 1.82, depth = 0.018, surfaceOffset = 0.035, metallic = false} },
    GLASS = { debris = { 184, 213, 216 }, mark = { 89, 108, 113 },
        sparks = false, glimmer = true, spread = 0.65,
        impactSound = { soundId = "rbxasset://sounds/icemetal.mp3", playbackSpeed = 1.68, volume = 0.28 },
        markStyle = {widthMin = 0.16, widthMax = 0.25, aspectMin = 1.04,
            aspectMax = 1.28, depth = 0.012, surfaceOffset = 0.027, metallic = false} },
    EARTH = { debris = { 148, 134, 108 }, mark = { 66, 62, 52 },
        sparks = false, glimmer = false, spread = 0.40,
        impactSound = { soundId = "rbxasset://sounds/metalgrass.mp3", playbackSpeed = 1.16, volume = 0.22 },
        markStyle = {widthMin = 0.20, widthMax = 0.34, aspectMin = 0.78,
            aspectMax = 1.12, depth = 0.020, surfaceOffset = 0.036, metallic = false} },
    STONE = { debris = { 182, 181, 169 }, mark = { 55, 54, 51 },
        sparks = false, glimmer = false, spread = 0.48,
        impactSound = { soundId = "rbxasset://sounds/metalstone.mp3", playbackSpeed = 1.20, volume = 0.28 },
        markStyle = {widthMin = 0.15, widthMax = 0.26, aspectMin = 0.86,
            aspectMax = 1.14, depth = 0.019, surfaceOffset = 0.032, metallic = false} },
    POLYMER = { debris = { 208, 211, 204 }, mark = { 42, 46, 44 },
        sparks = false, glimmer = false, spread = 0.46, dust = false,
        impactSound = { soundId = "rbxasset://sounds/metalstone.mp3", playbackSpeed = 1.42, volume = 0.24 },
        markStyle = {widthMin = 0.11, widthMax = 0.18, aspectMin = 0.90,
            aspectMax = 1.12, depth = 0.012, surfaceOffset = 0.025, metallic = false} },
    SOFT = { debris = { 172, 158, 140 }, mark = { 62, 54, 46 },
        sparks = false, glimmer = false, spread = 0.34, dust = false,
        impactSound = { soundId = "rbxasset://sounds/metalgrass.mp3", playbackSpeed = 0.94, volume = 0.18 },
        markStyle = {widthMin = 0.12, widthMax = 0.20, aspectMin = 0.96,
            aspectMax = 1.18, depth = 0.010, surfaceOffset = 0.021, metallic = false} },
}

-- Material-specific trajectories stay procedural and share the existing
-- reusable Part pool. These tables never create physics debris or raycasts.
local MOTION = {
    METAL = { gravity = 0.09, spin = 0.25, flicker = 0.32 },
    WOOD = { gravity = 0.58, spin = 2.40, flicker = 0 },
    GLASS = { gravity = 0.37, spin = 1.85, flicker = 0.12 },
    EARTH = { gravity = 0.84, spin = 1.10, flicker = 0 },
    STONE = { gravity = 0.68, spin = 0.95, flicker = 0 },
    POLYMER = { gravity = 0.46, spin = 1.45, flicker = 0 },
    SOFT = { gravity = 0.32, spin = 0.72, flicker = 0 },
}

function Profile.surfaceKind(materialName)
    return MATERIALS[materialName] or "STONE"
end

function Profile.fragmentMotion(materialName)
    return MOTION[Profile.surfaceKind(materialName)]
end

local ECO = { maxDistance = 70, cooldown = 0.16, fragments = 1,
    marks = 10, markSeconds = 3.4, muzzleFins = 0, muzzleLight = false }
local MOBILE = { maxDistance = 115, cooldown = 0.10, fragments = 2,
    marks = 16, markSeconds = 4.5, muzzleFins = 1, muzzleLight = false }
local MOBILE_QUALITY = { maxDistance = 145, cooldown = 0.075, fragments = 3,
    marks = 22, markSeconds = 5.6, muzzleFins = 2, muzzleLight = false }
local DESKTOP = { maxDistance = 160, cooldown = 0.06, fragments = 3,
    marks = 26, markSeconds = 6.5, muzzleFins = 2, muzzleLight = false }
local DESKTOP_QUALITY = { maxDistance = 195, cooldown = 0.045, fragments = 4,
    marks = 36, markSeconds = 8, muzzleFins = 2, muzzleLight = true }

function Profile.surface(materialName)
    return SURFACES[Profile.surfaceKind(materialName)]
end

-- Surface-aware bullet scar footprints, static and reused across all shots.
-- Thin/compact metal punctures, longer wooden splinters, wider loose dirt.
-- The same existing ImpactMarkPool still owns at most 10..36 Parts.
function Profile.markStyle(materialName)
    return Profile.surface(materialName).markStyle
end

-- Original weapon-specific thermal flash silhouettes. The existing preset
-- sets the Part count (0/1/2 fins on ECO/mobile/desktop); no extra assets,
-- geometry instances, RemoteEvents or allocations on RenderStepped.
local MUZZLE_SIGNATURES = {
    VectorSMG = {tint={255,231,173},coreRadius=0.17,finThickness=0.056,finWidth=0.22,
        finLength=0.39,advance=0.19,finAlpha=0.31,duration=0.052},
    Marksman = {tint={255,203,127},coreRadius=0.24,finThickness=0.08,finWidth=0.31,
        finLength=0.72,advance=0.30,finAlpha=0.26,duration=0.081},
    Revolver = {tint={255,177,91},coreRadius=0.26,finThickness=0.11,finWidth=0.43,
        finLength=0.46,advance=0.22,finAlpha=0.21,duration=0.077},
    AssaultRifle = {tint = {251, 212, 145}, coreRadius = 0.23,
        finThickness = 0.07, finWidth = 0.30, finLength = 0.55,
        advance = 0.24, finAlpha = 0.24, duration = 0.075},
    Pistol = {tint = {255, 222, 160}, coreRadius = 0.16,
        finThickness = 0.065, finWidth = 0.22, finLength = 0.31,
        advance = 0.18, finAlpha = 0.26, duration = 0.067},
    Shotgun = {tint = {255, 180, 99}, coreRadius = 0.35,
        finThickness = 0.13, finWidth = 0.48, finLength = 0.72,
        advance = 0.28, finAlpha = 0.18, duration = 0.095},
    Sniper = {tint = {255, 202, 119}, coreRadius = 0.28,
        finThickness = 0.095, finWidth = 0.36, finLength = 0.82,
        advance = 0.34, finAlpha = 0.22, duration = 0.090},
}

function Profile.muzzleSignature(weaponId)
    if weaponId == "Knife" then return nil end
    return MUZZLE_SIGNATURES[weaponId] or MUZZLE_SIGNATURES.AssaultRifle
end

function Profile.budget(preset, touch, distance)
    local level = preset == "ECO" and ECO
        or (preset == "QUALITY" and (touch and MOBILE_QUALITY or DESKTOP_QUALITY))
        or (touch and MOBILE or DESKTOP)
    if type(distance) == "number" and distance > level.maxDistance then return nil end
    return level
end

-- Shooter-side 3D confirmation is only emitted on validated server damage.
function Profile.hitFeedback(preset, touch, distance, headshot, killed)
    if type(distance) ~= "number" or distance ~= distance
        or distance < 0 or distance == math.huge
        or not Profile.budget(preset, touch, distance) then return nil end
    -- Scale within the preset range so distant cues do not shrink to a dot.
    local close = distance < 7
    local scale = close and 0.62 or math.clamp(distance / 42, 1, 2.6)
    local ticks = killed and 4 or (headshot and 3 or 2)
    if close then
        ticks = 2
    elseif preset == "ECO" then
        ticks = math.min(ticks, 3)
    end
    return {
        duration = killed and 0.26 or (headshot and 0.20 or 0.17),
        ticks = ticks,
        firstAngle = headshot and not killed and math.pi * 0.5 or math.pi * 0.25,
        radius = (killed and 0.31 or (headshot and 0.26 or 0.19)) * scale,
    }
end

function Profile.hitPriority(headshot, killed)
    return killed and 3 or (headshot and 2 or 1)
end

-- A real shotgun kill must override a body-hit glint from the same volley.
function Profile.shouldDisplayHit(now, lastAt, lastPriority, priority, lowerPriorityHold)
    if type(now) ~= "number" or now ~= now or math.abs(now) == math.huge
        or type(lastAt) ~= "number" or lastAt ~= lastAt
        or type(priority) ~= "number" or priority < 1 then return false end
    if now < lastAt then return false end
    lastPriority = lastPriority or 0
    local interval = priority < lastPriority and (lowerPriorityHold or 0.11) or 0.11
    return now - lastAt >= interval or priority > lastPriority
end

function Profile.pelletVisualCount(preset, touch, distance)
    if not Profile.budget(preset, touch, distance) then return 0 end
    if preset == "ECO" then return 1 end
    if touch and preset ~= "QUALITY" then return 2 end
    return 3
end

function Profile.tracer(distance)
    if type(distance) ~= "number" or distance ~= distance
        or math.abs(distance) == math.huge then return nil end
    local d = math.clamp(distance, 0, 1500)
    if d < 0.10 then return nil end
    -- Short tracers now travel: no static laser bar filling the whole ray.
    return { length = math.min(29, d * 0.36),
        duration = math.clamp(d / 2400, 0.045, 0.15) }
end

-- Each firearm keeps its existing muzzle tint but gets a distinct tracer
-- silhouette: a wider, softer shotgun streak, a long bright sniper line and
-- a thin quick SMG dash. Bounded values share the same pooled Part budget.
local TRACER_STYLES = {
    AssaultRifle = { width = 0.047, lengthScale = 1.00, alpha = 0.13, durationScale = 1.00 },
    VectorSMG = { width = 0.036, lengthScale = 0.86, alpha = 0.12, durationScale = 0.86 },
    Pistol = { width = 0.040, lengthScale = 0.92, alpha = 0.12, durationScale = 0.92 },
    Shotgun = { width = 0.075, lengthScale = 0.80, alpha = 0.10, durationScale = 1.12 },
    Sniper = { width = 0.060, lengthScale = 1.25, alpha = 0.16, durationScale = 1.20 },
    Marksman = { width = 0.054, lengthScale = 1.15, alpha = 0.15, durationScale = 1.10 },
    Revolver = { width = 0.052, lengthScale = 0.96, alpha = 0.14, durationScale = 1.00 },
}
Profile.TRACER_MAX_LENGTH = 36

function Profile.tracerStyle(weaponId, distance)
    local base = Profile.tracer(distance)
    if not base then return nil end
    local style = type(weaponId) == "string" and TRACER_STYLES[weaponId]
        or TRACER_STYLES.AssaultRifle
    local muzzle = type(weaponId) == "string" and MUZZLE_SIGNATURES[weaponId]
        or MUZZLE_SIGNATURES.AssaultRifle
    local tint = muzzle.tint
    return {
        length = math.min(Profile.TRACER_MAX_LENGTH, base.length * style.lengthScale),
        duration = math.clamp(base.duration * style.durationScale, 0.045, 0.17),
        width = style.width,
        endWidth = style.width * 0.54,
        alpha = style.alpha,
        tint = { tint[1], tint[2], tint[3] },
    }
end

return Profile
