-- Common coordinates for physical objectives and the briefing diagram.
local Plan={}
Plan.MUSTER={x=0,z=130}
Plan.BEACON={x=0,z=149}
Plan.AID={x=7,z=142}
Plan.ARMOR={x=-7,z=142}
Plan.KIT={z=118,spacing=9}
Plan.RELAYS={{x=-51,z=35},{x=51,z=-39}}
Plan.AREAS={
	{x=0,z=11,w=64,d=73,tone="HALL"},
	{x=-118,z=0,w=64,d=52,tone="DOCK"},
	{x=118,z=0,w=64,d=52,tone="DOCK"},
	{x=-100,z=103,w=24,d=22,tone="FREIGHT"},
	{x=100,z=103,w=24,d=22,tone="FREIGHT"},
	{x=-100,z=-103,w=24,d=22,tone="FREIGHT"},
	{x=100,z=-103,w=24,d=22,tone="FREIGHT"},
}
Plan.ROUTES={
	{{x=0,z=125},{x=-39,z=100},{x=-39,z=-37},{x=0,z=-37},{x=0,z=-18}},
	{{x=0,z=125},{x=39,z=100},{x=39,z=-37},{x=0,z=-37}},
}
function Plan.toBoard(x,z)
	return 342+x*1.50,224+z*1.05
end
function Plan.gateState(present,open)
	return present and (open and "OPEN" or "CLOSED") or "UNAVAILABLE"
end
return Plan
