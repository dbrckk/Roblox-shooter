-- Admission order and spectator UI do not grant combat or alter wave outcomes.
local Plan={}
Plan.QUEUE_ATTRIBUTE="TZSurvivalQueuePosition"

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

function Plan.queuePositions(players,members,joined,excluding)
	local ranked=Plan.sortQueue(table.clone(players),members,joined)
	local positions,count={},0
	for _,player in ipairs(ranked) do
		if player~=excluding and members[player]~=true and joined[player]~=nil then
			count+=1
			positions[player]=count
		end
	end
	return positions
end

function Plan.visibleRank(rank)
	return type(rank)=="number" and rank>=1 and rank<=999 and rank%1==0 and rank or nil
end

Plan.DEFERRED_ATTRIBUTE="TZSurvivalDeploymentDeferred"
function Plan.deploymentOpen(stage)
	return stage=="DEPLOY" or stage=="PREPARE"
end

function Plan.watching(stage,alive)
	return not alive and (stage=="WAVE" or stage=="PREPARE" or stage=="EXTRACT" or stage=="DEPLOY")
end

function Plan.status(stage,alive,member,loading,seats,capacity,rank,deferred)
	if alive or not Plan.watching(stage,alive) then return nil end
	if member and loading then return "LOADING" end
	if not member and type(seats)=="number" then
		if seats>=capacity then return "FULL" end
		if seats+(Plan.visibleRank(rank) or 1)>capacity then return "QUEUED" end
	end
	if stage=="EXTRACT" then return "EXTRACT" end
	if stage=="PREPARE" or stage=="DEPLOY" then return "CHECKPOINT" end
	return member and (deferred and "DEFERRED" or "RETURN") or "JOIN"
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
