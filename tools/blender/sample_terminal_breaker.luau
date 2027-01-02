-- Sample authoritative presentation curves for the Blender review source.
-- Seconds and duration use the same constants as the Roblox wave.
local pose = require("../../src/shared/SurvivalPosePlan")
local plan = require("../../src/shared/SurvivalPlan")
local fps = 60
local impact = math.round(plan.SHOCK_WINDUP*fps)
local function emit(clip, duration, sample)
	for i=0,math.round(duration*fps) do
		local angles = {sample(i/fps, i)}
		print(clip,i+1,table.unpack(angles,1,6))
	end
end
emit("Veille",1,function(t)
	return pose.pose("BREAKER",0,0,t,nil,nil,nil,nil,nil,false)
end)
emit("Marche",1,function(t)
	return pose.pose("BREAKER",t*math.pi*2,8,t,nil,nil,nil,nil,nil,false)
end)
emit("Frappe",1.3,function(t,i)
	local release=.60
	return pose.pose("BREAKER",0,0,t,t<release and release or nil,0,
		t>=release and release or nil,nil,nil,false)
end)
emit("Onde",plan.SHOCK_WINDUP+.68,function(t,i)
	local release=plan.SHOCK_WINDUP
	return pose.pose("BREAKER",0,0,t,i<impact and release or nil,0,
		i>=impact and release or nil,0,i>=impact and release or nil,false)
end)
print("IMPACT",impact+1)
