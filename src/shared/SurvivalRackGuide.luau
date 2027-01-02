local RackSign=if script then require(script.Parent:WaitForChild("SurvivalRackSign")) else require("./SurvivalRackSign")
local Guide={ATTRIBUTE="TZRackGuide",DURATION=32}
local order=RackSign.order()

function Guide.next(id,isLocked)
	for i=(table.find(order,id) or 0)+1,#order do
		if isLocked(order[i]) then return order[i] end
	end
	return nil
end

function Guide.encode(id,now)
	if not RackSign.get(id) then return nil end
	return ("%s:%.3f"):format(id,now+Guide.DURATION)
end

function Guide.read(raw,now)
	if type(raw)~="string" or #raw>55 then return nil end
	local id,stamp=raw:match("^(%a+):(%d+%.%d+)$")
	local expires=tonumber(stamp)
	if RackSign.get(id) and expires and now<expires and expires-now<=Guide.DURATION+.002 then return id end
	return nil
end

function Guide.priority(stage,goal,hint,notice,warning)
	if stage~="PREPARE" and stage~="WAVE" then return false end
	if warning or notice or (goal~=nil and goal~="RELAY") then return false end
	return hint~="FIRE" and hint~="RELOAD" and hint~="CHOOSE_MODULE"
end

function Guide.approach(distance,height,occluded,fr)
	if math.abs(height)>=7 then return height>0 and (fr and "au-dessus" or "above") or (fr and "en dessous" or "below"),false end
	if occluded then return fr and "contourner" or "go around",false end
	if distance<=8 then return fr and "ici" or "here",false end
	return nil,true
end

return Guide
