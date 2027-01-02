-- Admission order and spectator UI do not grant combat or alter wave outcomes.
local Plan={}

function Plan.sortQueue(players,members,joined)
	table.sort(players,function(a,b)
		local ra,rb=members[a]==true,members[b]==true
		if ra~=rb then return ra end
		local aa,bb=joined[a] or math.huge,joined[b] or math.huge
		if aa~=bb then return aa<bb end
		return a.UserId<b.UserId
	end)
	return players
end

function Plan.watching(stage,alive)
	return not alive and (stage=="WAVE" or stage=="PREPARE" or stage=="EXTRACT" or stage=="DEPLOY")
end

function Plan.status(stage,alive,member,loading,seats,capacity)
	if alive or not Plan.watching(stage,alive) then return nil end
	if member and loading then return "LOADING" end
	if not member and type(seats)=="number" and seats>=capacity then return "FULL" end
	if stage=="EXTRACT" then return "EXTRACT" end
	if stage=="PREPARE" or stage=="DEPLOY" then return "CHECKPOINT" end
	return member and "RETURN" or "JOIN"
end

function Plan.choose(candidates,previous,cycle)
	table.sort(candidates,function(a,b) return a.id<b.id end)
	for i, candidate in ipairs(candidates) do
		if candidate.id==previous then
			return cycle and candidates[i % #candidates+1] or candidate
		end
	end
	return candidates[1]
end
return Plan
