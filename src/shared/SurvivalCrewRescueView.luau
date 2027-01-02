-- Presentation state only. The prompt path remains the sole gameplay authority.
local View={}
View.NET_GRACE=.24
View.RECHECK=.12
View.DISTANCE=36

function View.active(now,untilTime)
	return type(untilTime)=="number" and now<untilTime and untilTime-now<2
end

function View.progress(now,untilTime,hold)
	if not View.active(now,untilTime) then return 0 end
	-- Never show 100% before a confirmed revival removes the marker.
	return math.clamp(1-(untilTime-View.NET_GRACE-now)/hold,0,.94)
end

function View.pose(downed,receiving,helping)
	if downed then
		-- Bowed head and one raised forearm. No root transform.
		return receiving and .13 or .30, -.56, .06, -.24, .12
	elseif helping then
		-- Both arms extend, with a tucked right elbow.
		return .17, -.64, -.20, -.78, .10
	end
	return nil
end
return View
