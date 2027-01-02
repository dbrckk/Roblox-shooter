local Plan = {}
Plan.VERSION = 1
Plan.KINDS = {WALKER=true,SPRINTER=true,BRUISER=true,BREAKER=true,PHASER=true}
-- glTF front is +Z; after turning toward Roblox forward (-Z), X swaps sides.
Plan.PARTS = {
	{"TORSO","Torso",0,3},
	{"HEAD","Head",0,4.5},
	{"LEFT_ARM","Right Arm",-1.5,3},
	{"RIGHT_ARM","Left Arm",1.5,3},
	{"LEFT_LEG","Right Leg",-.5,1},
	{"RIGHT_LEG","Left Leg",.5,1},
}

function Plan.calibrationScale(x,y,z,xy,xz,yz,handedness)
	local scale = (x+y+z)/12
	if not (scale>.00001 and scale<100) then return nil end
	for _, length in ipairs({x,y,z}) do
		if math.abs(length/(4*scale)-1)>.035 then return nil end
	end
	if math.max(math.abs(xy),math.abs(xz),math.abs(yz))>.025 or handedness<.97 then return nil end
	return scale
end

function Plan.validPiece(x,y,z,dx,dy,dz)
	return math.min(x,y,z) >= .012 and math.max(x,y,z) <= 3.4
		and math.max(math.abs(dx),math.abs(dy),math.abs(dz)) <= 1.65
end

return Plan
