local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summary = require(Shared.SurvivalRunSummary)
local Stats = {}
local tallies = setmetatable({}, {__mode="k"})

function Stats.reset(player)
	tallies[player] = nil
	player:SetAttribute(Summary.ATTRIBUTE,nil)
end

function Stats.note(player,key,count)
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
