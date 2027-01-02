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
Modules.CAPACITOR_ARMOR = 12
Modules.CRYO_HEAL = 14

Modules.BUILDS = table.freeze({
	COLD={fr="Surtension froide",en="Cold Surge",
		previewFr="Surtension froide : onde renforcée sur une cible gelée.",
		previewEn="Cold Surge: stronger pulse on a chilled target."},
	CAPACITOR={fr="Blindage capacitif",en="Capacitor Armor",
		previewFr="Onde réussie : +12 armure, une fois par vague.",
		previewEn="Land a pulse: +12 armor, once per wave."},
	CRYO={fr="Givre réparateur",en="Restorative Frost",
		previewFr="Élimination d’une cible gelée : +14 PV, 1×/vague.",
		previewEn="Finish a chilled target: +14 HP, once per wave."},
})

function Modules.pair(first,second)
	if first==second or type(first)~="string" or type(second)~="string" then return nil end
	if first=="COIL" and second=="FROST" or first=="FROST" and second=="COIL" then return "COLD" end
	if first=="COIL" and second=="MEDIC" or first=="MEDIC" and second=="COIL" then return "CAPACITOR" end
	if first=="FROST" and second=="MEDIC" or first=="MEDIC" and second=="FROST" then return "CRYO" end
	return nil
end

function Modules.loadout(player)
	return Modules.pair(player:GetAttribute("IYSurvivalModule"),player:GetAttribute("IYSurvivalModuleSecondary"))
end

function Modules.refill(amount,maximum,bonus)
	return math.max(0,math.min(bonus,maximum-amount))
end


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

Modules.OFFER_SLOT="TZSurvivalOfferedModuleSlot"
local FIRST,SECOND=Modules.slot(2),Modules.slot(4)
function Modules.offerSlot(wave,offered)
	if offered==nil then return Modules.slot(wave) end
	if type(wave)~="number" then return nil end
	if (offered==FIRST and wave>=2) or (offered==SECOND and wave>=4) then return offered end
	return nil
end
function Modules.lateSlot(wave,first,second)
	if type(wave)~="number" or wave<2 then return nil end
	if not first then return FIRST end
	if wave>=4 and not second then return SECOND end
	return nil
end

function Modules.has(player,id)
	return player:GetAttribute("IYSurvivalModule")==id
		or player:GetAttribute("IYSurvivalModuleSecondary")==id
end

function Modules.canSelect(stage,wave,member,alive,offer,serial,id,chosen,first,now,deadline,offered)
	return stage=="PREPARE" and Modules.offerSlot(wave,offered)~=nil and member==true and alive==true and not chosen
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
