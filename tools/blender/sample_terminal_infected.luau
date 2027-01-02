-- Curves used by the same runtime pose solver, sampled at one full cycle.
local Pose=require("../../src/shared/SurvivalPosePlan")
local Plan=require("../../src/shared/SurvivalPlan")
local fps=60
for _,kind in ipairs({"WALKER","SPRINTER","BRUISER"}) do
	local wave=4
	local ordinal=({WALKER=1,SPRINTER=8,BRUISER=4})[kind]
	-- Wave 4 alternates the priority at ordinal 4 and 8. Use a standard
	-- wave to get the sprinter's own statistics, not a heavy-wave bruiser.
	if kind=="SPRINTER" then wave,ordinal=2,4 end
	local spec=Plan.enemyFor(wave,ordinal,Plan.forWave(wave,1))
	assert(spec.kind==kind)
	local phaseStep=Pose.advance(kind,0,spec.speed,1/fps)
	local steps=math.round(2*math.pi/phaseStep)
	local function sample(name,length,fn)
		for i=0,length do
			local angles={fn(i)}
			print(kind,name,i+1,table.unpack(angles,1,6))
		end
	end
	sample("Veille",fps,function(i)
		return Pose.pose(kind,0,0,i/fps,nil,nil,nil,nil,nil,false)
	end)
	sample("Déplacement",steps,function(i)
		return Pose.pose(kind,i/steps*2*math.pi,spec.speed,i/fps,nil,nil,nil,nil,nil,false)
	end)
	sample("Frappe",math.round((spec.windup+.58)*fps),function(i)
		local t=i/fps
		return Pose.pose(kind,0,0,t,t<spec.windup and spec.windup or nil,0,
			t>=spec.windup and spec.windup or nil,nil,nil,false)
	end)
end
