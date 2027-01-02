local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summary = require(Shared.SurvivalRunSummary)
local Stats = {}
local tallies = setmetatable({}, {__mode="k"})
local downs,revives,kills,cleared,breakers,phasers=0,0,0,0,0,0

function Stats.resetTeam()
	downs,revives,kills,cleared,breakers,phasers=0,0,0,0,0,0
end

function Stats.rescues()
	return downs,revives
end

function Stats.teamProgress()
	return kills,cleared,breakers,phasers
end

function Stats.waveCleared()
	cleared+=1
end

function Stats.confirmKill(player,kind)
	Stats.note(player,"kills")
	kills+=1
	if kind=="BREAKER" then breakers+=1
	elseif kind=="PHASER" then phasers+=1 end
end

function Stats.reset(player)
	tallies[player] = nil
	player:SetAttribute(Summary.ATTRIBUTE,nil)
end

function Stats.note(player,key,count)
	if key=="downs" then downs+=1; return end
	if key=="revives" then revives+=1 end
	local tally = tallies[player]
	if not tally then tally={}; tallies[player]=tally end
	tally[key] = (tally[key] or 0)+(count or 1)
end

function Stats.finish(members, extracted)
	for player in pairs(members) do
		player:SetAttribute(Summary.ATTRIBUTE,Summary.encode(tallies[player] or {},extracted and extracted[player]==true))
	end
end

return Stats
