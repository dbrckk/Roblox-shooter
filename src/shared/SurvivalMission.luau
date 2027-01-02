-- Optional shared target. It never grants rewards or closes an evacuation window.
local Plan=if script then require(script.Parent:WaitForChild("SurvivalPlan")) else require("./SurvivalPlan")
local Mission={ATTRIBUTE="TZSurvivalMission"}
local STEP=Plan.EVACUATION_INTERVAL
local MAX=200
local STATES={ACTIVE=true,READY=true,ACHIEVED=true,EARLY=true,INCOMPLETE=true}

function Mission.target(previous,crew)
	if not previous then return STEP end
	local total,same=0,0
	for player in pairs(crew) do
		total+=1
		if previous.crew[player] then same+=1 end
	end
	if total==0 or same*2<=total then return STEP end
	local wave=previous.wave
	local goal=previous.extracted and math.max(previous.goal,(math.floor(wave/STEP)+1)*STEP) or previous.goal
	return math.clamp(goal,STEP,MAX)
end

function Mission.snapshot(goal,cleared,extracted,finished)
	local state=finished and (extracted and (extracted>=goal and "ACHIEVED" or "EARLY") or "INCOMPLETE")
		or (cleared>=goal and "READY" or "ACTIVE")
	return {goal=goal,cleared=math.clamp(cleared,0,goal),state=state}
end

function Mission.encode(m)
	return ("%d,%d,%s"):format(m.goal,m.cleared,m.state)
end

function Mission.decode(raw)
	if type(raw)~="string" or #raw>30 then return nil end
	local goal,cleared,state=raw:match("^(%d+),(%d+),(%u+)$")
	goal,cleared=tonumber(goal),tonumber(cleared)
	if not goal or goal<STEP or goal>MAX or goal%STEP~=0 or cleared>goal or not STATES[state] then return nil end
	if (state=="READY" or state=="ACHIEVED") and cleared~=goal then return nil end
	if (state=="ACTIVE" or state=="EARLY") and cleared>=goal then return nil end
	return {goal=goal,cleared=cleared,state=state}
end

function Mission.prepare(m,wave,fr)
	if not m or (m.state~="ACTIVE" and m.state~="READY") then return nil end
	if wave==m.goal and m.state=="ACTIVE" then
		return (fr and "Objectif : extraire après V%d" or "Goal: extract after W%d"):format(m.goal)
	end
	return m.state=="ACTIVE" and (fr and "Extraction visée : %d · %d/%d vagues" or "Target extract: %d · %d/%d waves")
		:format(m.goal,m.cleared,m.goal) or nil
end

function Mission.result(m,fr)
	if not m then return nil end
	if m.state=="ACHIEVED" then return (fr and "Objectif rempli · Extraction %d+" or "Goal met · Extraction %d+"):format(m.goal) end
	if m.state=="EARLY" then return (fr and "Extraction réussie avant l’objectif %d" or "Extracted before goal %d"):format(m.goal) end
	if m.state=="INCOMPLETE" then
		if m.cleared==m.goal then return (fr and "Vague %d franchie · Pas d’extraction" or "Wave %d cleared · No extraction"):format(m.goal) end
		return (fr and "Objectif extraction %d · %d/%d vagues" or "Extraction goal %d · %d/%d waves"):format(m.goal,m.cleared,m.goal)
	end
	return nil
end
return Mission
