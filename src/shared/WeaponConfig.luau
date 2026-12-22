local WeaponConfig = {}

WeaponConfig.Order = {
	"AssaultRifle",
	"Pistol",
	"Shotgun",
	"Sniper",
	"Knife",
}

WeaponConfig.Definitions = {
    AssaultRifle = {
        displayName = "AR-24 | Assault Rifle", kind = "Raycast", automatic = true, magazineSize = 30, reloadSeconds = 2.15,
        fireCooldown = 0.115, damage = 24, headshotDamage = 38,
        range = 440, spreadDegrees = 1.1, aimFov = 58,
        fireSoundId = "rbxasset://sounds/snap.wav", fireVolume = 0.44,
        soundLayers = {
            { soundId = "rbxasset://sounds/snap.wav", volume = 0.54, playbackSpeed = 0.92 },
            { soundId = "rbxasset://sounds/electronicpingshort.wav", volume = 0.16, playbackSpeed = 0.53 },
        },
        recoilKick = 0.085,
    },
    Shotgun = {
        displayName = "B-8 | Tactical Shotgun", kind = "Pellet", automatic = false, magazineSize = 6, reloadSeconds = 2.55,
        fireCooldown = 0.84, damage = 13, headshotDamage = 16,
        pellets = 8, spreadDegrees = 5.1, range = 115, aimFov = 62,
        surfaceImpactGain = 0.45,
        fireSoundId = "rbxasset://sounds/snap.wav", fireVolume = 0.85,
        soundLayers = {
            { soundId = "rbxasset://sounds/snap.wav", volume = 0.9, playbackSpeed = 0.67 },
            { soundId = "rbxasset://sounds/bass.wav", volume = 0.34, playbackSpeed = 1.65 },
        },
        recoilKick = 0.2,
    },
	Pistol = {
		displayName = "Pistol",
        aimFov = 62,
        magazineSize = 14,
        reloadSeconds = 1.45,
		kind = "Raycast",
		fireCooldown = 0.22,
		damage = 36,
		headshotDamage = 100,
		range = 700,
		fireSoundId = "rbxasset://sounds/electronicpingshort.wav",
		fireVolume = 0.55,
		firePlaybackSpeed = 0.68,
		soundLayers = {
			{ soundId = "rbxasset://sounds/electronicpingshort.wav", volume = 0.62, playbackSpeed = 0.58 },
			{ soundId = "rbxasset://sounds/snap.wav", volume = 0.18, playbackSpeed = 1.35 },
		},
		recoilKick = 0.1,
	},

	Sniper = {
		displayName = "Sniper",
        magazineSize = 5,
        reloadSeconds = 2.7,
		kind = "Raycast",
		fireCooldown = 1.15,
		damage = 82,
		headshotDamage = 150,
		range = 1500,
		zoomFieldOfView = 32,
		fireSoundId = "rbxasset://sounds/bass.wav",
		fireVolume = 0.75,
		firePlaybackSpeed = 1.15,
		soundLayers = {
			{ soundId = "rbxasset://sounds/bass.wav", volume = 0.82, playbackSpeed = 1.08 },
			{ soundId = "rbxasset://sounds/electronicpingshort.wav", volume = 0.28, playbackSpeed = 0.42 },
		},
		recoilKick = 0.18,
	},

	Knife = {
		displayName = "Throwing Knife",
		kind = "Projectile",
		fireCooldown = 0.78,
		damage = 100,
		headshotDamage = 100,
		range = 290,
		projectileSpeed = 190,
		projectileLifetime = 2.1,
		fireSoundId = "rbxasset://sounds/snap.wav",
		fireVolume = 0.5,
		firePlaybackSpeed = 1.2,
		soundLayers = {
			{ soundId = "rbxasset://sounds/snap.wav", volume = 0.5, playbackSpeed = 1.15 },
			{ soundId = "rbxasset://sounds/electronicpingshort.wav", volume = 0.12, playbackSpeed = 1.8 },
		},
		recoilKick = 0.08,
	},
}

-- The five input slots remain stable. Presets replace slots 1 and 2.
WeaponConfig.All = table.clone(WeaponConfig.Order)
local mechanisms = {
    VectorSMG = {soundId="rbxasset://sounds/metal.mp3",volume=0.11,playbackSpeed=1.84},
    Marksman = {soundId="rbxasset://sounds/woodmetal.mp3",volume=0.21,playbackSpeed=0.78},
    Revolver = {soundId="rbxasset://sounds/metal.mp3",volume=0.22,playbackSpeed=0.64},
}
local function weapon(id, name, base, size, seconds, interval, body, head, range, cone, fov, speed)
    local def = table.clone(WeaponConfig.Definitions[base])
    def.displayName, def.magazineSize, def.reloadSeconds = name, size, seconds
    def.automatic, def.fireCooldown = id == "VectorSMG", interval
    def.damage, def.headshotDamage, def.range = body, head, range
    def.spreadDegrees, def.aimFov = cone, fov
    def.recoilKick = id == "VectorSMG" and 0.058 or 0.14
    def.soundLayers = {}
    for _,layer in ipairs(WeaponConfig.Definitions[base].soundLayers) do
        local voice = table.clone(layer)
        voice.playbackSpeed *= speed
        table.insert(def.soundLayers,voice)
    end
    def.soundLayers[2] = mechanisms[id]
    WeaponConfig.Definitions[id] = def
    table.insert(WeaponConfig.All,id)
end
weapon("VectorSMG","VX-9 | SMG","AssaultRifle",32,1.9,0.082,16,24,185,1.45,62,1.26)
weapon("Marksman","DR-12 | Marksman","AssaultRifle",12,2.4,0.34,48,82,820,0.08,44,0.78)
weapon("Revolver","H-40 | Revolver","Pistol",6,2.25,0.49,55,105,465,0.14,53,0.71)

function WeaponConfig.get(weaponId)
	return WeaponConfig.Definitions[weaponId]
end

function WeaponConfig.pelletDamage(config,distance,headshot)
    local scale=math.clamp(1-distance/config.range*0.55,0.45,1)
    return (headshot and config.headshotDamage or config.damage)*scale
end

-- Ideal unarmored target. The server sums unrounded pellets per humanoid.
function WeaponConfig.shotCeiling(config,distance,headshot)
    if distance>config.range then return 0 end
    if not config.pellets then return headshot and config.headshotDamage or config.damage end
    local pellet=WeaponConfig.pelletDamage(config,distance,headshot)
    local total=0
    for _=1,config.pellets do total+=pellet end
    return math.max(1,math.floor(total+0.5))
end

function WeaponConfig.isValid(weaponId)
	return WeaponConfig.Definitions[weaponId] ~= nil
end

-- A weapon swap never cancels the cooldown of the previous accepted shot.
-- This pure rule is shared by server validation and client prediction.
function WeaponConfig.nextGlobalFireAt(weaponId, firedAt)
    local definition = WeaponConfig.get(weaponId)
    assert(definition, "Unknown weapon cadence")
    assert(type(firedAt) == "number" and firedAt == firedAt
        and firedAt >= 0 and firedAt < math.huge, "Invalid shot timestamp")
    return firedAt + definition.fireCooldown
end

return WeaponConfig
