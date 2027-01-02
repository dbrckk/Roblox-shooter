-- Local lane markers for the actual native map. '+' Z points back to the spawn.
-- No straight arrow sends players through the powered bulkhead.
local Routes={}
Routes.MAX_MARKS=50
Routes.MAX_GUIDES=8
Routes.TYPES={
	HALL={code="03",fr="HALL DE TRI",en="SORTING HALL",rgb={129,203,227},notches=2},
	DOCK={code="04",fr="RAMPES DES QUAIS",en="DOCK RAMPS",rgb={195,173,235},notches=3},
	RELAY={code="05",fr="RELAIS",en="RELAYS",rgb={232,165,108},notches=1},
	EXIT={code="06",fr="EXTRACTION",en="EXTRACTION",rgb={138,223,187},notches=4},
}
Routes.JUNCTIONS={
	{kind="HALL",x=-40,z=67,dx=0,dz=-1,guide=true},
	{kind="HALL",x=40,z=67,dx=0,dz=-1,guide=true},
	{kind="HALL",x=-34,z=-36,dx=1,dz=0},
	{kind="HALL",x=34,z=-36,dx=-1,dz=0},
	{kind="HALL",x=0,z=-38,dx=0,dz=1,guide=true},
	{kind="RELAY",suffix=" A",x=-38,z=35,dx=-1,dz=0,guide=true},
	{kind="RELAY",suffix=" B",x=38,z=-44,dx=1,dz=0,guide=true},
	{kind="DOCK",x=-134,z=65,dx=0,dz=-1,guide=true},
	{kind="DOCK",x=134,z=65,dx=0,dz=-1,guide=true},
	{kind="EXIT",x=0,z=141.5,dx=0,dz=1},
}
function Routes.markers()
	local result=table.clone(Routes.JUNCTIONS)
	local function strip(kind,x,z,dx,dz)
		table.insert(result,{kind=kind,x=x,z=z,dx=dx,dz=dz})
	end
	for _,s in ipairs({-1,1}) do
		for _,z in ipairs({105,94,83,74,54,43,20,7,-17,-28}) do
			strip("HALL",s*40,z,0,-1)
		end
		for _,x in ipairs({22,12}) do strip("HALL",s*x,-36,-s,0) end
		for _,z in ipairs({79,72}) do strip("DOCK",s*134,z,0,-1) end
		for _,z in ipairs({127,136,145}) do strip("EXIT",s*11,z,0,1) end
	end
	strip("RELAY",-45,35,-1,0)
	strip("RELAY",45,-43,1,0)
	return result
end

function Routes.safeShape(m)
	return Routes.TYPES[m.kind]~=nil and math.abs(m.x)<165 and math.abs(m.z)<160
		and math.abs(m.dx)+math.abs(m.dz)==1
		and not (math.abs(m.x)<34 and math.abs(m.z-61)<=4)
end
return Routes
