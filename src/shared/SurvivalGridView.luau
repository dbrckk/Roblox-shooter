-- Recent relay transition, consumed only by cosmetic guidance.
local View={}
View.NOTICE=4
View.DISTANCE=62
View.RUNGS=4
View.LIFT=.045

function View.encode(index,mask,now)
	return ("%d:%d:%.3f"):format(index,mask,now)
end

function View.decode(raw,currentMask,now)
	if type(raw)~="string" or #raw>42 then return nil end
	local index,mask,stamp=raw:match("^([12]):([123]):(%d+%.%d+)$")
	index,mask,stamp=tonumber(index),tonumber(mask),tonumber(stamp)
	if not stamp or mask~=currentMask or (mask~=index and mask~=3) then return nil end
	local age=now-stamp
	if age<-.002 or age>=View.NOTICE then return nil end
	return index,mask,math.max(0,age)
end

function View.powered(mask,present,open)
	return mask==3 and present==true and open==true
end

function View.rungs(age,reduced)
	if reduced or age==nil then return View.RUNGS end
	return math.clamp(1+math.floor(age/.19),1,View.RUNGS)
end

function View.notice(goal,index,mask,open,routeable)
	if not index then return nil end
	if goal=="RELAY" and mask~=3 then return "HANDOFF" end
	if goal~=nil or mask~=3 then return nil end
	if open then return routeable and "PASSAGE" or "OPEN" end
	return "GRID"
end
return View
