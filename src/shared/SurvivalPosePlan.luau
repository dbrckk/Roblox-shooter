-- Only four R6 limb rotations. No world-space/root/head transforms and no hit logic.
local P={}
local STRIDE={
	WALKER={.42,.37,.09,7.8}, SPRINTER={.62,.68,.095,12.4},
	BRUISER={.31,.24,.14,6.6}, BREAKER={.27,.23,.18,6.0},
	PHASER={.38,.34,.15,8.2},
}
local RECOVER={WALKER=.32,SPRINTER=.28,BRUISER=.46,BREAKER=.65,PHASER=.56}

local function ease(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

function P.advance(kind,phase,pace,step)
	local style=STRIDE[kind] or STRIDE.WALKER
	return (phase+math.clamp(step,0,.10)*math.min(style[4],math.max(0,pace)*.77))%(2*math.pi)
end

function P.pose(kind,phase,pace,now,windup,start,swing,special,release,reduced)
	local style=STRIDE[kind] or STRIDE.WALKER
	local b=style[3]
	local swingAmount=math.sin(phase)*math.min(style[1],math.max(0,pace)*.057)
	local offset=kind=="PHASER" and .20 or kind=="SPRINTER" and -.29 or 0
	-- Shoulder pitch, shoulder roll (left/right), then both hip pitches.
	local lp,rp,lr,rr,lh,rh=offset-swingAmount*style[2],-offset+swingAmount*style[2],
		b,-b,swingAmount,-swingAmount
	if reduced then lp,rp,lh,rh=0,0,0,0 end

	if type(start)=="number" and type(windup)=="number" and now>=start and now<windup+.28 and start<windup then
		local fraction=ease((now-start)/(windup-start))
		local ability=type(special)=="number" and math.abs(special-start)<.015
		if reduced then fraction=1 end
		if ability and kind=="PHASER" then
			return -.78*fraction,-1.31*fraction,.47*fraction+.10,-.24*fraction-.08,
				-.10*fraction,.11*fraction,"FRACTURE"
		elseif ability and kind=="BREAKER" then
			return -1.13*fraction,-1.13*fraction,.37*fraction+.12,-.37*fraction-.12,
				.09*fraction,-.09*fraction,"SHOCK"
		end
		local leftLead=kind=="PHASER" or kind=="SPRINTER"
		return -(leftLead and .97 or .56)*fraction,-(leftLead and .56 or .97)*fraction,
			b+.12*fraction,-b-.10*fraction,.06*fraction,-.07*fraction,"WINDUP"
	end
	if type(swing)=="number" then
		local age=now-swing
		local length=RECOVER[kind] or RECOVER.WALKER
		if age>=0 and age<length then
			local t=ease(age/length)
			local ability=type(release)=="number" and math.abs(release-swing)<.015
			if reduced then
				return .18*(1-t),.14*(1-t),b,-b,0,0,"RECOVERY"
			elseif ability and kind=="PHASER" then
				return .49*(1-t),.76*(1-t),b+.21*(1-t),-b-.19*(1-t),
					-.12*(1-t),.16*(1-t),"RECOVERY"
			elseif ability and kind=="BREAKER" then
				return .77*(1-t),.77*(1-t),b+.14*(1-t),-b-.14*(1-t),
					.16*(1-t),-.16*(1-t),"RECOVERY"
			else
				return .65*(1-t),.55*(1-t),b,-b,0,0,"RECOVERY"
			end
		end
	end
	return lp,rp,lr,rr,lh,rh,pace>.65 and "MOVE" or "IDLE"
end

return P
