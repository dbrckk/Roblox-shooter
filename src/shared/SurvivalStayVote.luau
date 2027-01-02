-- Pure consensus helpers. Only the server creates ballots or supplies the living cohort.
local Vote={}
Vote.CONFIRM=1.5
Vote.RETRY=.30

function Vote.new(token,deadline)
	return {token=token,deadline=deadline,votes={},lastAt={},group={},count=0,since=nil}
end

function Vote.open(state,now,armed)
	return state~=nil and not armed and now<state.deadline
end

function Vote.canStart(now,deadline)
	return type(deadline)=="number" and now+Vote.CONFIRM<deadline
end

function Vote.toggle(state,team,player,token,wanted,now,armed)
	if not Vote.open(state,now,armed) or token~=state.token or type(wanted)~="boolean"
		or (wanted and not Vote.canStart(now,state.deadline))
		or now<(state.lastAt[player] or -math.huge)+Vote.RETRY then return false end
	for _,member in ipairs(team) do
		if member.player==player and member.character then
			if (state.votes[player]==member.character)==wanted then return false end
			state.lastAt[player]=now
			state.votes[player]=wanted and member.character or nil
			return true
		end
	end
	return false
end

function Vote.evaluate(state,team,now,armed)
	if not Vote.open(state,now,armed) or #team==0 then return 0,nil,false end
	local group,count,same={},0,state.count==#team
	for _,member in ipairs(team) do
		group[member.player]=member.character
		if state.group[member.player]~=member.character then same=false end
		if state.votes[member.player]==member.character then count+=1 end
	end
	local removed={}
	for player,character in pairs(state.votes) do
		if group[player]~=character then table.insert(removed,player) end
	end
	for _,player in ipairs(removed) do state.votes[player]=nil end
	state.group,state.count=group,#team
	if not same or count~=#team then state.since=nil end
	if count==#team then state.since=state.since or now end
	local deadline=state.since and state.since+Vote.CONFIRM
	if deadline and deadline>=state.deadline then deadline=nil end
	return count,deadline,deadline~=nil and now>=deadline
end

return Vote
