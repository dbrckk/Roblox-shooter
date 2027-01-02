-- Center of the north bulkhead, aligned with the clear aisle beside the loading deck.
local Gate = {WALL_WIDTH=64,WALL_HEIGHT=16,WIDTH=11,HEIGHT=11,THICKNESS=3,X=0,Z=61}

function Gate.sections()
	local side = (Gate.WALL_WIDTH-Gate.WIDTH)/2
	local lintel = Gate.WALL_HEIGHT-Gate.HEIGHT
	return {
		{x=-Gate.WIDTH/2-side/2,y=Gate.WALL_HEIGHT/2,w=side,h=Gate.WALL_HEIGHT},
		{x=Gate.WIDTH/2+side/2,y=Gate.WALL_HEIGHT/2,w=side,h=Gate.WALL_HEIGHT},
		{x=0,y=Gate.HEIGHT+lintel/2,w=Gate.WIDTH,h=lintel},
	}
end

function Gate.inClosingZone(dx,y,dz)
	return math.abs(dx)<=Gate.WIDTH/2+3 and y>=-3 and y<=Gate.HEIGHT+3
		and math.abs(dz)<=Gate.THICKNESS/2+4
end

function Gate.nextOpen(powered,isOpen,occupied)
	return powered or (isOpen and occupied)
end

-- This display never equates restored power with an open physical passage.
function Gate.status(mask,isOpen,powered)
	if isOpen then
		return powered and "PASSAGE OUVERT / OPEN" or "DÉGAGEZ / KEEP CLEAR"
	end
	if mask==1 then return "RELAIS B REQUIS / RELAY B NEEDED" end
	if mask==2 then return "RELAIS A REQUIS / RELAY A NEEDED" end
	if mask==3 then return "PASSAGE FERMÉ / GATE CLOSED" end
	return "2 RELAIS REQUIS / 2 RELAYS"
end

function Gate.markers(mounted)
	local marks={}
	local z=Gate.THICKNESS/2+(mounted and .91 or .24)
	for _,face in ipairs({-1,1}) do
		for circuit=1,2 do
			local side=circuit==1 and -face or face
			marks[#marks+1]={circuit=circuit,x=side*(Gate.WIDTH/2+.24),z=face*z}
		end
	end
	return marks
end

return Gate
