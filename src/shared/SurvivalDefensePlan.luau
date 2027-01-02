-- Fictional map ability: no damage, projectiles, or physical collision.
local Plan={RADIUS=10,DURATION=7,FACTOR=.62,ACTIVATION=.65}
Plan.LURE_RADIUS,Plan.LURE_DURATION,Plan.LURE_STOP=16,5,4
Plan.SUPPORT_RADIUS,Plan.SUPPORT_GAIN,Plan.SUPPORT_DISPLAY=9,18,2
Plan.GRID_BONUS=2
function Plan.duration(lure,support,powered)
	if support then return Plan.SUPPORT_DISPLAY end
	return (lure and Plan.LURE_DURATION or Plan.DURATION)+(powered and Plan.GRID_BONUS or 0)
end
Plan.ZONES={
	{code="G-01",fr="FRET",en="FREIGHT",spots={{-59,65},{-57,96},{-54,108},{-80,58}}},
	{code="G-02",fr="RELAIS",en="RELAYS",spots={{58,-64},{54,-92},{62,-118},{81,-64}}},
	{code="L-01",fr="PARVIS",en="APRON",lure=true,spots={{-23,-81},{-21,-94},{23,-85},{21,-99}}},
	{code="S-01",fr="FRET EST",en="EAST FREIGHT",support=true,spots={{56,101},{62,116},{57,84},{38,109}}},
}
function Plan.new()
	return {used=false,untilTime=0}
end
function Plan.activate(field,now,deadline,allowed,duration)
	if not allowed or field.used or now>=deadline then return false end
	field.used,field.untilTime=true,math.min(now+(duration or Plan.DURATION),deadline)
	return true
end
function Plan.active(field,now)
	return field.used and now<field.untilTime
end
function Plan.contains(x,y,z)
	return y>=0 and y<=6 and x*x+z*z<=Plan.RADIUS*Plan.RADIUS
end
function Plan.supportGain(armor,capacity,x,y,z)
	if y<1 or y>5 or x*x+z*z>Plan.SUPPORT_RADIUS^2 then return 0 end
	return math.max(0,math.min(capacity-armor,Plan.SUPPORT_GAIN))
end
function Plan.lureAction(spec,windup,x,y,z)
	if windup or spec.shockwave or spec.fracture or y<1 or y>5 then return nil end
	local distance=x*x+z*z
	if distance>Plan.LURE_RADIUS^2 then return nil end
	return distance<=Plan.LURE_STOP^2 and "HOLD" or "APPROACH"
end
function Plan.speed(base,alreadySlowed,inside,boss)
	if boss or not inside then return alreadySlowed end
	return math.min(alreadySlowed,base*Plan.FACTOR)
end
function Plan.signal(waveLive,now,distance,maxDistance,windup,iced,lured)
	if not waveLive or distance>maxDistance or (windup and windup>now) then return nil end
	return lured and "LURE" or iced and "FROST" or nil
end
Plan.NOTICE_ATTRIBUTE="TZDefenseReceipt"
Plan.SQUAD_NOTICE_ATTRIBUTE="TZDefenseSquadCue"
local codes={"G-01","G-02","L-01"}
function Plan.squadReach(x,y,z)
	return y>=1 and y<=5 and x*x+z*z<=28^2
end
function Plan.squadNotice(code,endsAt)
	local index=table.find(codes,code)
	if not index then return nil end
	return Plan.notice(index==3 and "LURE" or "FROST",endsAt,index)
end
local notices={
	FROST={"GIVRE ACTIF · %d s","FROST ACTIVE · %d s"},
	LURE={"LEURRE ACTIF · %d s","LURE ACTIVE · %d s"},
	ARMOR={"BALISE · +%g ARMURE","BEACON · +%g ARMOR"},
	TEAM={"BALISE · ALLIÉS PROTÉGÉS : %d","BEACON · ALLIES SHIELDED: %d"},
	EMPTY={"AUCUN GAIN · CHARGE CONSERVÉE","NO GAIN · CHARGE KEPT"},
}
function Plan.notice(kind,endsAt,value)
	return ("%s|%.6f|%g"):format(kind,endsAt,value or 0)
end
function Plan.readNotice(value,now,fr)
	if type(value)~="string" or #value>64 then return nil end
	local kind,untilTime,amount=value:match("^([A-Z]+)|([%d%.]+)|([%d%.]+)$")
	untilTime,amount=tonumber(untilTime),tonumber(amount)
	local template=notices[kind]
	if not template or not untilTime or not amount or untilTime<=now or untilTime-now>Plan.DURATION+Plan.GRID_BONUS then return nil end
	if kind=="ARMOR" and (amount<=0 or amount>Plan.SUPPORT_GAIN) then return nil end
	if kind=="TEAM" and (amount<1 or amount>8 or amount%1~=0) then return nil end
	local remaining=math.ceil(untilTime-now)
	local timed=kind=="FROST" or kind=="LURE"
	local result=template[fr and 1 or 2]:format(timed and remaining or amount)
	if not timed or amount==0 then return result end
	if (kind=="FROST" and (amount==1 or amount==2)) or (kind=="LURE" and amount==3) then
		return codes[amount].." · "..result
	end
	return nil
end
return Plan
