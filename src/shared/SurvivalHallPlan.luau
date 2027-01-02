-- Interior surfaces match the original course; no new traversal geometry.
local Plan={}
Plan.BAY_Z={-12,9,30}
Plan.CIRCUITS={
	[1]={side=-1,name="A",fr="TRI OUEST",en="WEST SORTING"},
	[2]={side=1,name="B",fr="TRI EST",en="EAST SORTING"},
}

function Plan.wallMatches(side,x,y,z,w,h,d,alignment)
	return (side==-1 or side==1) and math.abs(x-side*30)<=.04 and math.abs(y-8)<=.04
		and math.abs(z-11)<=.04 and math.abs(w-3)<=.04 and math.abs(h-16)<=.04
		and math.abs(d-72)<=.04 and alignment>.998
end

function Plan.circuit(mask,index)
	if index==1 and (mask==1 or mask==3) then return true end
	return index==2 and (mask==2 or mask==3)
end

function Plan.board(x,imageY,z,side)
	-- Inside faces sit just clear of the native wall and its fitted relief.
	return x-side*1.90,imageY,z
end

return Plan
