local View={ATTRIBUTE="TZReplayState",VOTE_ATTRIBUTE="IYSurvivalReplayVote"}
View.READ_SECONDS=6
View.READY_SECONDS=2
local function timing(value)
	return type(value)=="number" and value==value and value>0 and value<1e11
end

function View.schedule(now,opened,deadline,unanimous,unanimousSince)
	if not unanimous then return deadline,nil end
	local since=unanimousSince or now
	return math.min(deadline,math.max(opened+View.READ_SECONDS,since+View.READY_SECONDS)),since
end

function View.encode(token,ready,total,nextAt,deadline)
	return ("%d,%d,%d,%.3f,%.3f"):format(token,ready,total,nextAt,deadline)
end

function View.decode(raw)
	if type(raw)~="string" or #raw>85 then return nil end
	local token,ready,total,nextAt,deadline=raw:match("^(%d+),(%d+),(%d+),(%d+%.%d+),(%d+%.%d+)$")
	token,ready,total,nextAt,deadline=tonumber(token),tonumber(ready),tonumber(total),tonumber(nextAt),tonumber(deadline)
	if not token or token<1 or token>1e9 or not total or total>8 or ready>total
		or not timing(nextAt) or not timing(deadline) or nextAt>deadline then return nil end
	return {token=token,ready=ready,total=total,nextAt=nextAt,deadline=deadline}
end

return View
