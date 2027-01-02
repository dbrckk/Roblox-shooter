-- Display-only bounds, deliberately separate from station interaction geometry.
local Plan = {}
Plan.VERSION=1
Plan.PROFILES={
	RELAY={w=2.5,h=4.07,d=1.81},
	BEACON={w=2.65,h=4.40,d=1.64},
	MARKER={w=.85,h=1.75,d=.85},
	AID={w=4.4,h=3.04,d=2.14},
	ARMOR={w=4.4,h=3.04,d=2.14},
	SUPPLY={w=4.4,h=3.04,d=2.14},
}
local STATES={
	LOCKED={true,246,164,72},
	OPEN={true,255,195,103},
	ARMED={true,88,228,199},
	HOLD={true,199,255,234},
	OFF={false,88,228,199},
}

function Plan.appearance(state)
	local spec=STATES[state] or STATES.OFF
	return spec[1],spec[2],spec[3],spec[4]
end

function Plan.validPiece(kind,role,x,y,z,dx,dy,dz)
	local p=Plan.PROFILES[kind]
	if not p or (role~="BODY" and role~="LENS") then return false end
	if not (math.min(x,y,z)>=.012 and x<=p.w*1.04 and y<=p.h*1.04 and z<=p.d*1.04) then return false end
	if not (math.abs(dx)+x/2<=p.w/2+.065 and math.abs(dz)+z/2<=p.d/2+.065
		and dy-y/2>=-.065 and dy+y/2<=p.h+.065) then return false end
	if role=="BODY" and dy-y/2>.075 then return false end
	return true
end

return Plan
