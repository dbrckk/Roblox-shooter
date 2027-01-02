-- Only four R6 limb rotations. No world-space/root/head transforms and no hit logic.
local P={}
local STRIDE={
	WALKER={.42,.37,.09,7.8}, SPRINTER={.62,.68,.095,12.4},
	BRUISER={.31,.24,.14,6.6}, BREAKER={.27,.23,.18,6.0},
	PHASER={.38,.34,.15,8.2},
}
local ATTACK={
	WALKER={-.60,-1.03,.10,-.12,.025,-.065,.65,.55},
	SPRINTER={-1.02,-.71,-.13,.10,-.08,.09,.82,.62},
	BRUISER={-.75,-.88,-.39,.35,.07,-.07,.63,.70},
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

-- Blend live velocity without feeding cosmetic lag back into navigation.
-- Braking settles faster than acceleration so a planted enemy stops skating.
function P.smoothPace(previous, measured, dt)
	measured=math.clamp(measured,0,24)
	local responsiveness=measured<previous and 22 or 14
	local pace=previous+(measured-previous)*math.min(1,math.max(0,dt)*responsiveness)
	return pace<.18 and 0 or pace
end

function P.gait(kind,phase,pace,reduced)
	local style=STRIDE[kind] or STRIDE.WALKER
	local b=style[3]
	if reduced then return 0,0,b,-b,0,0 end
	local wave=math.sin(phase)
	local amplitude=math.min(style[1],math.max(0,pace)*.057)
	local swing=wave*amplitude
	local effort=ease(pace/5)
	if kind=="WALKER" then
		-- One leg swings freely; the other trails and catches on a shorter arc.
		local drag=math.sin(phase+.39)*amplitude
		return -.23-swing*.42,-.08+drag*.29,
			b-.06*effort,-b-.025*effort,swing,-drag*.66
	elseif kind=="SPRINTER" then
		-- Long stride and both shoulders forward, with a stronger drive arm.
		return -.25-.24*effort-swing*.60,-.12-.29*effort+swing*.49,
			b-.16*effort,-b+.12*effort,swing,-swing
	elseif kind=="BRUISER" then
		-- A longer planted beat and outward elbows give the heavy silhouette.
		local step=swing*(.76+.24*wave*wave)
		local load=wave*wave*effort
		return -.16-step*.40,-.19+step*.40,
			-.15-.12*load,.15+.12*load,step,-step
	end
	local offset=kind=="PHASER" and .20 or 0
	return offset-swing*style[2],-offset+swing*style[2],b,-b,swing,-swing
end

function P.pose(kind,phase,pace,now,windup,start,swing,special,release,reduced)
	local style=STRIDE[kind] or STRIDE.WALKER
	local b=style[3]

	if type(start)=="number" and type(windup)=="number" and now>=start and now<windup+.28 and start<windup then
		local fraction=ease((now-start)/(windup-start))
		local ability=type(special)=="number" and math.abs(special-start)<.015
		if reduced then fraction=1 end
		if ability and kind=="PHASER" then
			return -.78*fraction,-1.31*fraction,.47*fraction+.10,-.24*fraction-.08,
				-.10*fraction,.11*fraction,"FRACTURE"
		elseif ability and kind=="BREAKER" then
			-- The clenched guard then wide split are distinct silhouettes.
			-- Reach the warning pose early and keep it through server release.
			local clock=math.clamp((now-start)/(windup-start),0,1)
			local brace=ease(clock/.36)
			local open=ease((clock-.36)/.42)
			if reduced then brace,open=1,1 end
			local pitch=-.57*brace-.56*open
			local spread=.18+.06*brace-1.23*open
			local plant=.10*open
			return pitch,pitch,spread,-spread,plant,-plant,"SHOCK"
		end
		local attack=ATTACK[kind]
		if attack then
			local l,r,rl,rr,hl,hr=P.gait(kind,phase,pace,reduced)
			local keep=1-fraction
			return l*keep+attack[1]*fraction,r*keep+attack[2]*fraction,
				rl*keep+attack[3]*fraction,rr*keep+attack[4]*fraction,
				hl*keep+attack[5]*fraction,hr*keep+attack[6]*fraction,"WINDUP"
		end
		local leftLead=kind=="PHASER"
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
				-- The impact opens at the exact authoritative wave timestamp.
				-- One short follow-through, then settle without root motion.
				local settle=ease((age-.11)/(length-.11))
				local strikes=ease(age/.11)
				local pitch=-1.13*(1-strikes)+.66*strikes*(1-settle)
				local spread=-.99+1.00*strikes+.17*settle
				return pitch,pitch,spread,-spread,.10*(1-settle),-.10*(1-settle),"RECOVERY"
			elseif ATTACK[kind] then
				local attack=ATTACK[kind]
				local l,r,rl,rr,hl,hr=P.gait(kind,phase,pace,false)
				local keep=1-t
				return attack[7]*keep+l*t,attack[8]*keep+r*t,
					attack[3]*keep+rl*t,attack[4]*keep+rr*t,hl*t,hr*t,"RECOVERY"
			elseif kind=="BRUISER" then
				return .63*(1-t),.70*(1-t),-.15-.16*(1-t),.15+.16*(1-t),0,0,"RECOVERY"
			else
				return .65*(1-t),.55*(1-t),b,-b,0,0,"RECOVERY"
			end
		end
	end
	local lp,rp,lr,rr,lh,rh=P.gait(kind,phase,pace,reduced)
	return lp,rp,lr,rr,lh,rh,pace>.65 and "MOVE" or "IDLE"
end

return P
