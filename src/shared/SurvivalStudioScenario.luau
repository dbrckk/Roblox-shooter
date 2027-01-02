-- Trusted, pre-launch options for local Studio: no client remote or public configuration.
local Scenario = {}
local PRESETS = {
	MODULES={wave=2,points=160},
	BUILD={wave=4,points=420,first="FROST"},
	ASSAULT={wave=5,points=650,first="FROST",second="COIL"},
	FRACTURE={wave=10,points=840,first="FROST",second="COIL"},
	EXTRACTION={wave=5,points=0,extract=true},
	RESCUE={wave=1,points=0,rescue=true},
	PINCER={wave=7,points=0},
	STATIONS={wave=2,points=650,stations=true},
	DEFENSES={wave=5,points=0,defenses=true},
}

function Scenario.select(studio,name,minimum)
	if studio~=true or type(name)~="string" then return nil end
	local preset = PRESETS[name]
	if not preset then return nil end
	local result = table.clone(preset)
	result.name,result.minimum = name,(preset.rescue or minimum==2) and 2 or 1
	return result
end

function Scenario.seed(player,preset,seat)
	player:SetAttribute("IYSurvivalPoints",preset.points)
	player:SetAttribute("IYSurvivalLastClearedWave",preset.wave-1)
	if preset.stations then
		local c=player.Character
		local h=c and c:FindFirstChildOfClass("Humanoid")
		if h then h.Health=math.max(1,h.MaxHealth-31) end
		player:SetAttribute("IYSurvivalArmor",24)
	end
	if preset.defenses then player:SetAttribute("IYSurvivalArmor",seat==2 and 52 or 24) end
	if preset.first then player:SetAttribute("IYSurvivalModule",preset.first) end
	if preset.second then player:SetAttribute("IYSurvivalModuleSecondary",preset.second) end
end

return Scenario
