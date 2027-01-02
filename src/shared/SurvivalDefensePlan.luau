-- Fictional map ability: no damage, projectiles, or physical collision.
local Plan={RADIUS=10,DURATION=7,FACTOR=.62,ACTIVATION=.65}
Plan.LURE_RADIUS,Plan.LURE_DURATION,Plan.LURE_STOP=16,5,4
Plan.SUPPORT_RADIUS,Plan.SUPPORT_GAIN,Plan.SUPPORT_DISPLAY=9,18,2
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
return Plan
