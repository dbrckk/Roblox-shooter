-- Maintain one authoritative deadline and only shorten it with current unanimity.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local View=require(ReplicatedStorage:WaitForChild("Shared").SurvivalReplayView)
local Replay = {}
local serial = 0
local round

local function refresh(current,now)
	local total,ready = 0,0
	for player in pairs(current.members) do
		if player.Parent==Players then
			total += 1
			if current.votes[player] then ready += 1 end
		end
	end
	local nextAt,since=View.schedule(now,current.opened,current.deadline,total>0 and ready==total,current.since)
	current.since=since
	if total~=current.total or ready~=current.ready or current.nextAt~=nextAt then
		current.total,current.ready,current.nextAt=total,ready,nextAt
		workspace:SetAttribute(View.ATTRIBUTE,View.encode(current.token,ready,total,nextAt,current.deadline))
	end
	return total
end

function Replay.vote(player, token, wanted)
	local current = round
	if not current or token~=current.token or type(wanted)~="boolean"
		or not current.members[player] or player.Parent~=Players then return false end
	local now=workspace:GetServerTimeNow()
	refresh(current,now)
	if now>=current.nextAt or ((current.votes[player]==true)==wanted) then return false end
	current.votes[player] = wanted or nil
	player:SetAttribute(View.VOTE_ATTRIBUTE,wanted and token or nil)
	refresh(current,now)
	return true
end

function Replay.start()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "SurvivalReplayReady"
	remote.OnServerEvent:Connect(Replay.vote)
	remote.Parent = ReplicatedStorage
end

function Replay.open(members, duration)
	serial += 1
	local now = workspace:GetServerTimeNow()
	local current = {token=serial,members=members,votes={},opened=now,deadline=now+duration}
	round = current
	refresh(current,now)
	return current.deadline
end

function Replay.waitForNext()
	local current = round
	if not current then return end
	while round==current do
		local now = workspace:GetServerTimeNow()
		local total=refresh(current,now)
		if total==0 or now>=current.nextAt then break end
		task.wait(math.min(.20,current.nextAt-now))
	end
	if round==current then
		round = nil
		workspace:SetAttribute(View.ATTRIBUTE,nil)
		for player in pairs(current.votes) do
			if player.Parent==Players then player:SetAttribute(View.VOTE_ATTRIBUTE,nil) end
		end
	end
end

return Replay
