local Map=if script then require(script.Parent:WaitForChild("SurvivalMapPlan")) else require("./SurvivalMapPlan")
local Plan={}
Plan.WIDTH=14.4
Plan.DEPTH=15
Plan.CLEAR_WIDTH=10
Plan.CLEAR_HEIGHT=8.2
Plan.HEIGHT=9.7
Plan.FLANK=8
Plan.ENTRY=8
Plan.ZONES={
	{code="02-W",title="TRAVERSE FRET",en="FREIGHT CROSSING",rgb={234,182,115},
		options={{x=-65,z=111},{x=-62,z=119},{x=-65,z=101},{x=-65,z=120}}},
	{code="05-E",title="TRAVERSE RELAIS",en="RELAY CROSSING",rgb={146,209,221},
		options={{x=65,z=-108},{x=62,z=-116},{x=65,z=-99},{x=69,z=-111}}},
}

function Plan.bounds(p)
	return {x=p.x,z=p.z,w=Plan.WIDTH+2*Plan.FLANK,d=Plan.DEPTH+2*Plan.ENTRY}
end

function Plan.candidate(p)
	local area=Plan.bounds(p)
	if math.abs(p.x)<60 or math.abs(p.x)+area.w/2>85 or math.abs(p.z)+area.d/2>152 then return false end
	-- Protect the main corridors and objectives even when a piece has been deleted in Studio.
	if not Map.clearPocket({x=p.x,z=p.z,w=Plan.WIDTH,d=Plan.DEPTH}) then return false end
	return true
end

function Plan.blocks()
	local wall=(Plan.WIDTH-Plan.CLEAR_WIDTH)/2
	local edge=(Plan.CLEAR_WIDTH+wall)/2
	return {
		{label="west rib",x=-edge,y=Plan.HEIGHT/2,w=wall,h=Plan.HEIGHT,d=Plan.DEPTH},
		{label="east rib",x=edge,y=Plan.HEIGHT/2,w=wall,h=Plan.HEIGHT,d=Plan.DEPTH},
		{label="roof",x=0,y=(Plan.HEIGHT+Plan.CLEAR_HEIGHT)/2,w=Plan.CLEAR_WIDTH,h=Plan.HEIGHT-Plan.CLEAR_HEIGHT,d=Plan.DEPTH},
	}
end

function Plan.select(zone,clear)
	for _,spot in ipairs(zone.options) do
		if Plan.candidate(spot) and clear(Plan.bounds(spot)) then return spot end
	end
	return nil
end
return Plan
