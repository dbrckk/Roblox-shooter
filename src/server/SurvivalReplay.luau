-- Shorten the existing automatic break only when every remaining participant is ready.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replay = {}
local MIN_REPORT = 3
local serial = 0
local round

local function refresh(current)
	local total,ready = 0,0
	for player in pairs(current.members) do
		if player.Parent==Players then
			total += 1
			if current.votes[player] then ready += 1 end
		end
	end
	if total~=current.total or ready~=current.ready then
		current.total,current.ready = total,ready
		workspace:SetAttribute("IYSurvivalReplayTotal",total)
		workspace:SetAttribute("IYSurvivalReplayReady",ready)
	end
	local nextAt=total>0 and ready==total and math.min(current.earliest,current.deadline) or current.deadline
	if current.nextAt~=nextAt then
		current.nextAt=nextAt
		workspace:SetAttribute("TZReplayNextAt",nextAt)
	end
	return total,ready
end

function Replay.vote(player, token)
	local current = round
	if not current or token~=current.token or not current.members[player] or player.Parent~=Players
		or current.votes[player] or workspace:GetServerTimeNow()>=current.deadline then return false end
	current.votes[player] = true
	player:SetAttribute("IYSurvivalReplayVote",token)
	refresh(current)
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
	local current = {token=serial,members=members,votes={},deadline=now+duration,earliest=now+MIN_REPORT}
	round = current
	refresh(current)
	workspace:SetAttribute("IYSurvivalReplayToken",current.token)
	return current.deadline
end

function Replay.waitForNext()
	local current = round
	if not current then return end
	while round==current do
		local now = workspace:GetServerTimeNow()
		local total,ready = refresh(current)
		if total==0 or now>=current.deadline or (now>=current.earliest and ready==total) then break end
		task.wait(.20)
	end
	if round==current then
		round = nil
		workspace:SetAttribute("IYSurvivalReplayToken",nil)
		workspace:SetAttribute("TZReplayNextAt",nil)
	end
end

return Replay
