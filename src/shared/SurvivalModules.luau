-- Module parameters are shared for honest UI copy; effects and choices are server-owned.
local Modules = {}
Modules.ORDER = {"COIL","FROST","MEDIC"}
Modules.COIL_DAMAGE = 18
Modules.COIL_RADIUS = 12
Modules.COIL_LIMIT = 2
Modules.COIL_COOLDOWN = 3
Modules.COMBO_DAMAGE = 28
Modules.COMBO_EXTEND = .75
Modules.COMBO_HUD_SECONDS = 2
Modules.FROST_SECONDS = 1.5
Modules.FROST_SPEED = .72
Modules.FROST_RECOVERY = 2
Modules.MEDIC_ARMOR = 20
Modules.MEDIC_SHIELD = 5

Modules.CARDS = {
	COIL={fr="Bobine",en="Coil",detailFr="Une élimination affaiblit jusqu’à 2 infectés proches.",
		detailEn="A kill weakens up to 2 nearby infected.",accent={255,192,103}},
	FROST={fr="Cryogivre",en="Frost",detailFr="Un impact ralentit sa cible de 28 % pendant 1,5 s.",
		detailEn="A hit slows its target by 28% for 1.5s.",accent={132,218,255}},
	MEDIC={fr="Secouriste",en="Medic",detailFr="+20 armure par vague tenue. Secours : bouclier de 5 s.",
		detailEn="+20 armor per clear. Revives grant a 5s shield.",accent={147,239,188}},
}
function Modules.slot(wave)
	if wave==2 then return "IYSurvivalModule" end
	if wave==4 then return "IYSurvivalModuleSecondary" end
	return nil
end

function Modules.has(player,id)
	return player:GetAttribute("IYSurvivalModule")==id
		or player:GetAttribute("IYSurvivalModuleSecondary")==id
end

function Modules.canSelect(stage,wave,member,alive,offer,serial,id,chosen,first,now,deadline)
	return stage=="PREPARE" and Modules.slot(wave)~=nil and member==true and alive==true and not chosen
		and type(offer)=="number" and serial==offer and type(deadline)=="number" and now<deadline
		and type(id)=="string" and (id=="PASS" or (Modules.CARDS[id]~=nil and id~=first))
end

function Modules.slowedSpeed(base, now, slowedUntil)
	return type(slowedUntil)=="number" and now<slowedUntil and base*Modules.FROST_SPEED or base
end

function Modules.coilDamage(health, combo)
	-- Leave the finish (and its feedback / points) to a primary hit.
	return math.max(0,math.min(combo and Modules.COMBO_DAMAGE or Modules.COIL_DAMAGE,health-1))
end

function Modules.medicArmor(armor, capacity)
	return math.min(capacity,armor+Modules.MEDIC_ARMOR)
end

return Modules
