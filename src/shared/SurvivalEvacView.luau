-- No decisions or rewards here: use the wave director's timestamps and roster.
local View={}
View.STEPS=12
View.CONFIRM_SECONDS=1.6
View.DISTANCE=82

View.ARM_HOLD=.60
View.STAY_RECEIPT="TZStayResolved"
function View.canArm(now,deadline,zoneHold)
	return type(deadline)=="number" and now+zoneHold<deadline
end

function View.stayReceipt(wave,now)
	return ("%d,%.3f"):format(wave,now)
end

function View.continued(raw,wave,now)
	if type(raw)~="string" or #raw>42 then return false end
	local nextWave,at=raw:match("^(%d+),(%d+%.%d+)$")
	at=tonumber(at)
	return at~=nil and tonumber(nextWave)==wave and at<=now+.002 and now-at<4
end

function View.stayLabel(solo,confirmed,ready,alive,hold,now,nextWindow,fr)
	if confirmed and type(hold)=="number" then
		local left=math.max(0,math.ceil((hold-now)*10)/10)
		return (fr and "CONTINUER DANS %.1fs · ANNULER" or "CONTINUE IN %.1fs · UNDO"):format(left)
	end
	if solo then
		if confirmed then return fr and "ANNULER LA POURSUITE" or "CANCEL CONTINUING" end
		return (fr and "CONTINUER · EXTRACTION V%d" or "CONTINUE · EXTRACTION W%d"):format(nextWindow)
	end
	return (confirmed and (fr and "ANNULER LE VOTE · %d/%d" or "UNDO VOTE · %d/%d")
		or (fr and "VOTER POUR CONTINUER · %d/%d" or "VOTE TO CONTINUE · %d/%d")):format(ready,alive)
end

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

function View.state(stage,armed,hold,confirmed,now,deadline,zoneHold)
	if stage=="EXTRACT" then
		if not armed then
			return View.canArm(now,deadline,zoneHold) and "OPEN" or "LATE"
		end
		if type(hold)=="number" then return "HOLD" end
		return "ARMED"
	elseif stage=="EXTRACTED" and type(confirmed)=="number"
		and now>=confirmed and now-confirmed<View.CONFIRM_SECONDS then return "CONFIRMED" end
	return "OFF"
end

function View.guide(state)
	return state=="OPEN" or state=="ARMED" or state=="HOLD"
end

function View.board(state,present,total)
	if state=="OPEN" then return "ACTIVEZ LA BALISE / ARM THE BEACON","GO" end
	if state=="LATE" then return "TEMPS INSUFFISANT / TOO LATE TO ARM","WAIT" end
	if state=="HOLD" then return "RESTEZ DANS LE CERCLE / STAY IN THE RING","GO" end
	if state=="ARMED" then
		if type(total)=="number" and total>=1 and type(present)=="number" then
			return ("REGROUPEZ-VOUS / GROUP UP · %d/%d"):format(present,total),"WAIT"
		end
		return "BALISE ARMÉE / BEACON ARMED","WAIT"
	end
	return "FENÊTRE FERMÉE / WINDOW CLOSED","OFF"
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
