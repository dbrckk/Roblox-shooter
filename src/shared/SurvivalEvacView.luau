-- No decisions or rewards here: use the wave director's timestamps and roster.
local View={}
View.STEPS=12
View.CONFIRM_SECONDS=1.6
View.DISTANCE=82

function View.encode(statuses)
	local ids={}
	for id in pairs(statuses) do table.insert(ids,id) end
	table.sort(ids)
	local rows={}
	for _, id in ipairs(ids) do
		table.insert(rows,tostring(id)..(statuses[id] and "+" or "-"))
	end
	return table.concat(rows,",")
end

function View.missing(roster,ownId)
	local missing={}
	if type(roster)~="string" or #roster>180 then return missing end
	for row in string.gmatch(roster,"[^,]+") do
		local id,mark=row:match("^(-?%d+)([+-])$")
		id=tonumber(id)
		if id and id~=ownId and mark=="-" and #missing<8 then table.insert(missing,id) end
	end
	return missing
end

function View.state(stage,armed,hold,confirmed,now)
	if stage=="EXTRACT" then
		if not armed then return "OPEN" end
		if type(hold)=="number" then return "HOLD" end
		return "ARMED"
	elseif stage=="EXTRACTED" and type(confirmed)=="number"
		and now>=confirmed and now-confirmed<View.CONFIRM_SECONDS then return "CONFIRMED" end
	return "OFF"
end

function View.segments(state,ready,total,untilTime,now,holdSeconds,reduced)
	if state=="CONFIRMED" then return View.STEPS end
	if state=="HOLD" then
		if reduced then return View.STEPS-1 end
		return math.clamp(math.floor((1-(untilTime-now)/holdSeconds)*View.STEPS),0,View.STEPS-1)
	elseif state=="ARMED" and total>0 then
		return math.clamp(math.floor(ready/total*View.STEPS),0,View.STEPS-1)
	end
	return 0
end
return View
