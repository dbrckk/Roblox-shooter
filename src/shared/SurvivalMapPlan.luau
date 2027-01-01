-- Functional sectors of the survival map. Coordinates are map studs, not collision IDs.
local Map={}
Map.SECTORS={
	{code="01",fr="AIRE DE SECOURS",en="MUSTER POINT",x=0,z=130,rgb={115,232,192}},
	{code="02",fr="COUR DES CONTENEURS",en="FREIGHT YARD",x=-82,z=68,rgb={237,185,101}},
	{code="03",fr="HALL DE TRI",en="SORTING HALL",x=0,z=16,rgb={104,198,231}},
	{code="04",fr="QUAIS HAUTS",en="UPPER DOCKS",x=118,z=0,rgb={189,168,240}},
	{code="05",fr="COUR DES RELAIS",en="RELAY YARD",x=73,z=-83,rgb={227,153,109}},
	{code="06",fr="BALISE D’EXTRACTION",en="EXTRACTION BEACON",x=0,z=149,rgb={115,232,192}},
}
-- Compact cover pockets. Keep the centre spine, east/west loops and gate throat free.
Map.POCKETS={
	{id="W2",x=-69,z=80,w=12,d=4,h=4,facing=-1,tone="AMBER"},
	{id="E2",x=72,z=78,w=12,d=4,h=4,facing=1,tone="AMBER"},
	{id="W5",x=-69,z=-82,w=12,d=4,h=4,facing=-1,tone="BLUE"},
	{id="E5",x=71,z=-80,w=12,d=4,h=4,facing=1,tone="BLUE"},
	{id="W0",x=-52,z=91,w=5,d=5,h=2.8,facing=-1,tone="AMBER"},
	{id="E0",x=55,z=90,w=5,d=5,h=2.8,facing=1,tone="AMBER"},
}
Map.PROTECTED={
	{x1=-7,x2=7,z1=-117,z2=160}, -- start, hall and aligned portal opening
	{x1=-44,x2=-32,z1=-100,z2=133},
	{x1=32,x2=44,z1=-100,z2=133},
	{x1=-24,x2=24,z1=111,z2=157}, -- supplies, spawn, extraction
	{x1=-59,x2=-43,z1=27,z2=43},
	{x1=43,x2=59,z1=-47,z2=-31},
	{x1=-151,x2=-121,z1=22,z2=60}, -- high dock ramps
	{x1=121,x2=151,z1=22,z2=60},
}
Map.PLATES={
	{sector=1,x=-13,z=132,y=4.2},{sector=2,x=-80,z=83,y=4.9},
	{sector=2,x=82,z=80,y=4.9},{sector=3,x=0,z=53,y=7.6},
	{sector=4,x=124,z=20,y=15.4},{sector=4,x=-124,z=20,y=15.4},
	{sector=5,x=66,z=-81,y=4.8},{sector=5,x=-67,z=-83,y=4.8},
	{sector=6,x=13,z=149,y=4.2},
}
function Map.overlaps(a,x1,x2,z1,z2)
	return a.x+a.w/2>x1 and a.x-a.w/2<x2 and a.z+a.d/2>z1 and a.z-a.d/2<z2
end
function Map.clearPocket(a)
	if math.abs(a.x)+a.w/2>167 or math.abs(a.z)+a.d/2>165 then return false end
	for _,r in ipairs(Map.PROTECTED) do
		if Map.overlaps(a,r.x1,r.x2,r.z1,r.z2) then return false end
	end
	return true
end
return Map
