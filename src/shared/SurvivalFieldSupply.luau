-- Shared text and pure, capped rewards. Runtime grants are server-owned.
local Supply={}
Supply.FOLDER="Terminal Zero field supplies"
Supply.TTL=19
Supply.GUIDE_RADIUS=48
Supply.GUIDE_HEIGHT=6
Supply.TEAM_RADIUS=12
Supply.PICKUP_RADIUS=7.5
Supply.MAX_ACTIVE=2
Supply.PROFILES=table.freeze({
	AID={amount=24,title="TROUSSE / MEDKIT",marker="+  SOINS / AID",rgb={129,234,170}},
	ARMOR={amount=18,title="PLAQUE / PLATE",marker="◇  ARMURE / ARMOR",rgb={133,196,250}},
})

function Supply.afterKill(wave,kills,kind,healthNeed,armorNeed)
	if kind=="BREAKER" or kind=="PHASER" then
		return healthNeed>=armorNeed and "AID" or "ARMOR",true
	end
	if wave<2 or (kills~=6 and kills~=14) then return nil,false end
	return (wave+(kills==14 and 1 or 0))%2==0 and "ARMOR" or "AID",false
end

function Supply.activePhase(stage)
	return stage=="WAVE" or stage=="PREPARE" or stage=="EXTRACT"
end

function Supply.gain(kind,health,maxHealth,armor,armorCap)
	local profile=Supply.PROFILES[kind]
	if not profile or health<=0 then return 0 end
	local missing=kind=="AID" and maxHealth-health or armorCap-armor
	return math.max(0,math.min(profile.amount,missing))
end
function Supply.guideCandidate(kind,distance,height,expires,now,walkSpeed,health,maxHealth,armor,armorCap)
	if type(expires)~="number" or distance>Supply.GUIDE_RADIUS or math.abs(height)>Supply.GUIDE_HEIGHT then
		return false
	end
	local eta=math.max(0,distance-Supply.PICKUP_RADIUS)/math.max(4,walkSpeed)+.55
	if expires-now<=eta or Supply.gain(kind,health,maxHealth,armor,armorCap)<6 then return false end
	if kind=="AID" then return health<=maxHealth*.68 end
	return kind=="ARMOR" and armor<=20
end
return Supply
