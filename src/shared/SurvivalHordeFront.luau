-- Coarse visual cue for a real arrived horde, not a spawn controller.
local Plan=if script then require(script.Parent:WaitForChild("SurvivalPlan")) else require("./SurvivalPlan")
local Front={}
Front.ATTRIBUTE="TZHordeFront"
Front.CELL=24
Front.COOLDOWN=3.1
Front.SAME_SIDE=7.6
Front.TTL=2.35
Front.RANGE=172
Front.NEAR=15

local function finite(n)
	return type(n)=="number" and n==n and math.abs(n)<1e11
end

function Front.record(previous,now,wave,x,z,centerX,centerZ)
	if type(wave)~="number" or Plan.wavePattern(wave)~="SPLIT" or not finite(now) or now<0
		or not finite(x) or not finite(z) or not finite(centerX) or not finite(centerZ) then return nil end
	local sector=Plan.routeSector(x-centerX,z-centerZ)
	if previous then
		local age=now-previous.at
		if age<Front.COOLDOWN then return nil end
		local separation=math.abs(sector-previous.sector)
		if math.min(separation,8-separation)<2 and age<Front.SAME_SIDE then return nil end
	end
	return {at=now,wave=wave,sector=sector,x=math.round(x/Front.CELL)*Front.CELL,
		z=math.round(z/Front.CELL)*Front.CELL}
end

function Front.encode(event)
	return ("%d:%.3f:%d:%d"):format(event.wave,event.at,event.x,event.z)
end

function Front.read(raw,wave,now)
	if type(raw)~="string" or #raw>60 or type(wave)~="number" or Plan.wavePattern(wave)~="SPLIT" then return nil end
	local saved,clock,x,z=raw:match("^(%d+):(%d+%.%d+):(-?%d+):(-?%d+)$")
	x,z,clock=tonumber(x),tonumber(z),tonumber(clock)
	if tonumber(saved)~=wave or not clock or not x or not z
		or math.abs(x)>200 or math.abs(z)>200 or x%Front.CELL~=0 or z%Front.CELL~=0
		or now-clock<-.002 or now-clock>=Front.TTL then return nil end
	return x,z
end

function Front.direction(dx,dz,rightX,rightZ)
	local radius=dx*dx+dz*dz
	if radius>Front.RANGE^2 then return nil end
	if radius<Front.NEAR^2 then return 0 end
	-- Ignore camera pitch and roll. If looking straight up/down, wait for
	-- a meaningful horizontal heading instead of inventing a direction.
	local heading=rightX*rightX+rightZ*rightZ
	if heading<.16 then return nil end
	return Plan.routeSector(rightX*dx+rightZ*dz,rightZ*dx-rightX*dz)
end

return Front
