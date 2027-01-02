-- Fictional map ability: no damage, projectiles, or physical collision.
local Plan={RADIUS=10,DURATION=7,FACTOR=.62,ACTIVATION=.65}
Plan.ZONES={
	{code="G-01",fr="FRET",en="FREIGHT",spots={{-59,65},{-57,96},{-54,108},{-80,58}}},
	{code="G-02",fr="RELAIS",en="RELAYS",spots={{58,-64},{54,-92},{62,-118},{81,-64}}},
}
function Plan.new()
	return {used=false,untilTime=0}
end
function Plan.activate(field,now,deadline,allowed)
	if not allowed or field.used or now>=deadline then return false end
	field.used,field.untilTime=true,math.min(now+Plan.DURATION,deadline)
	return true
end
function Plan.active(field,now)
	return field.used and now<field.untilTime
end
function Plan.contains(x,y,z)
	return y>=0 and y<=6 and x*x+z*z<=Plan.RADIUS*Plan.RADIUS
end
function Plan.speed(base,alreadySlowed,inside,boss)
	if boss or not inside then return alreadySlowed end
	return math.min(alreadySlowed,base*Plan.FACTOR)
end
return Plan
