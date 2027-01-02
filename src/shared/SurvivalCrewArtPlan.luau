-- Companion to the survivor GLB's authored metres and rigid R6 pivots.
local Plan={}
Plan.VERSION=1
Plan.CALIBRATION_ORIGIN_X=10
Plan.VIEW_SCALE=.66
-- A half-turn brings glTF front (+Z) to Roblox forward (-Z).
Plan.HANDS={
	{role="LEFT",side="Right",x=.44},
	{role="RIGHT",side="Left",x=-.44},
}

function Plan.validHand(x,y,z,dx,dy,dz)
	return x>=.44 and x<=.70 and y>=.50 and y<=.79
		and z>=.90 and z<=1.15
		and math.abs(dx)<=.12 and math.abs(dy)<=.15 and math.abs(dz)<=.22
end

function Plan.validLimb(name,x,y,z,scale)
	if not (scale>=.85 and scale<=1.2) then return false end
	if name=="Head" then
		return math.abs(y/scale-1)<=.12 and x/scale>=.9 and x/scale<=2.1
			and z/scale>=.88 and z/scale<=1.15
	end
	local width=name=="Torso" and 2 or 1
	return math.abs(x/scale-width)<=.10 and math.abs(y/scale-2)<=.12
		and math.abs(z/scale-1)<=.10
end
return Plan
