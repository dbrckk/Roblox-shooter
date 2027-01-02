-- Authoritative co-op wave scheduler. Clients only read replicated status.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pathfinding = game:GetService("PathfindingService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.SurvivalPlan)
local StudioScenario = require(Shared.SurvivalStudioScenario)
local StayVote = require(Shared.SurvivalStayVote)
local EvacView = require(Shared.SurvivalEvacView)
local GridView = require(Shared.SurvivalGridView)
local WatchPlan = require(Shared.SurvivalWatchPlan)
local Debrief = require(Shared.SurvivalDebriefPlan)
local Mission = require(Shared.SurvivalMission)
local YardNav = require(script.Parent.SurvivalYardNav)
local YardPolicy = require(Shared.SurvivalYardNavPlan)
local HordeFront = require(Shared.SurvivalHordeFront)
local StationOffer = require(Shared.SurvivalStationOffer)
local RackOffer = require(Shared.SurvivalRackOffer)
local RackSign = require(Shared.SurvivalRackSign)
local Muster = require(Shared.SurvivalMusterPlan)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = require(Shared.SurvivalModules)
local ModuleService = require(script.Parent.SurvivalModuleService)
local Gate = require(script.Parent.SurvivalGate)
local RunStats = require(script.Parent.SurvivalRunStats)
local Replay = require(script.Parent.SurvivalReplay)
local Shockwave = require(script.Parent.SurvivalShockwave)
local Fracture = require(script.Parent.SurvivalFracture)
local Supply = require(Shared.SurvivalFieldSupply)
local Defense = require(script.Parent.SurvivalDefense)
local Drops = require(script.Parent.SurvivalFieldDrops)
local Rig = require(script.Parent.SurvivalRig)
local CrewArt = require(script.Parent.SurvivalCrewArt)
local Wayfinding = require(script.Parent.SurvivalWayfinding)
local EvacBoard = require(script.Parent.SurvivalEvacBoard)
local ObjectiveArt = require(script.Parent.SurvivalObjectiveArt)
local RelayLandmark = require(script.Parent.SurvivalRelayLandmark)
local Rescue = require(script.Parent.SurvivalRescue)
local Records = require(script.Parent.SurvivalRecords)
local Service = {}

local folder, started, rescue
local scenarioRun
local mission,previousMission
local lastEvacOutcome,lastEvacWave,lastEvacPresent,lastEvacTotal="NONE",0,0,0
local evacPad, evacPrompt, evacDeadline, evacArmed, showEvacMarkers, showEvacBoard
local staying,staySerial
local stayingPlayers={}
local relayMask, relays, stationPrompts = 0,{},{}
local members, enemies, loading = {}, {}, {}
local joined,joinSerial={},0
local pathJobs, serial, cursor = 0, 0, 0
local waveReentries, nextReentryAt = 0, 0
local pads = {}
for _, offset in ipairs({-133, -68, 0, 68, 133}) do
	table.insert(pads, Vector3.new(offset,3.3,-156))
	table.insert(pads, Vector3.new(offset,3.3,156))
	table.insert(pads, Vector3.new(-156,3.3,offset))
	table.insert(pads, Vector3.new(156,3.3,offset))
end

for _, sign in ipairs({-1,1}) do
	for _, side in ipairs({-1,1}) do
		table.insert(pads,Vector3.new(side*61,3.3,sign*127))
		table.insert(pads,Vector3.new(side*135,3.3,sign*50))
	end
end

local function status(phase, detail, wave, left, untilTime, reason)
	workspace:SetAttribute("IYSurvivalFailure",reason)
	workspace:SetAttribute("IYSurvivalWave",wave)
	workspace:SetAttribute("IYSurvivalSurge",Plan.isSurge(wave))
	workspace:SetAttribute("IYSurvivalRemaining",left)
	workspace:SetAttribute("IYSurvivalDeadline",untilTime or 0)
	workspace:SetAttribute("IYSurvivalStage",detail)
	workspace:SetAttribute("NeonMatchPhase",phase)
	Defense.phase(detail=="WAVE",untilTime)
end

local function living()
	local result = {}
	for player in pairs(members) do
		local ch = not loading[player] and player.Parent == Players and player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 and not rescue:isDown(player) then
			table.insert(result,{player=player,character=ch,humanoid=hum,root=root})
		end
	end
	return result
end

local function registerJoin(player)
	if joined[player] then return end
	joinSerial+=1
	joined[player]=joinSerial
	player:SetAttribute("IYSurvivalMember",false)
end

local function publishTeamSize(excluding)
	local count=0
	for player in pairs(members) do if player~=excluding and player.Parent==Players then count+=1 end end
	workspace:SetAttribute("IYSurvivalTeamSize",count)
	local players=Players:GetPlayers()
	local positions=WatchPlan.queuePositions(players,members,joined,excluding)
	for _,player in ipairs(players) do
		if player~=excluding then
			local position=positions[player]
			if player:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE)~=position then
				player:SetAttribute(WatchPlan.QUEUE_ATTRIBUTE,position)
			end
		end
	end
end

local function preparePlayers(reset)
	local nextMembers, count = {}, 0
	local list=WatchPlan.sortQueue(Players:GetPlayers(),members,joined)
	for _, player in ipairs(list) do
		if count >= Plan.MAX_PLAYERS then break end
		count += 1
		nextMembers[player] = true
		if not reset and not members[player] then ModuleService.markLate(player) end
		player:SetAttribute("IYSurvivalMember",true)
		player:SetAttribute("IYSurvivalReviveNoticeUntil",nil)
		player:SetAttribute("IYSurvivalRescueNoticeUntil",nil)
		if reset then
			ModuleService.reset(player)
			RunStats.reset(player)
			player:SetAttribute("TZSupplyUntil",nil)
			player:SetAttribute(StationOffer.ATTRIBUTE,nil)
			player:SetAttribute(RackOffer.ATTRIBUTE,nil)
			player:SetAttribute("TZSupplyKind",nil)
			player:SetAttribute("TZSupplyAmount",nil)
			player:SetAttribute("IYSurvivalPoints",0)
			player:SetAttribute("IYSurvivalLastWaveAward",0)
			player:SetAttribute("IYSurvivalLastClearedWave",nil)
			for _, weaponId in ipairs(Plan.KIT_ORDER) do
				local attr = Plan.kitAttribute(weaponId)
				if attr and player:GetAttribute(attr) then player:SetAttribute(attr,nil) end
			end
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not loading[player] and (reset or not hum or hum.Health <= 0) then
			player:SetAttribute("IYSurvivalArmor",0)
			loading[player] = true
			player:SetAttribute("IYSurvivalDeploying",true)
			task.spawn(function()
				local deployed=false
				pcall(function()
					if player.Parent ~= Players or not WatchPlan.deploymentOpen(workspace:GetAttribute("IYSurvivalStage")) then return end
					player:LoadCharacter()
					local char=player.Character
					if not char then return end
					if player.Parent ~= Players or not WatchPlan.deploymentOpen(workspace:GetAttribute("IYSurvivalStage")) then
						-- Discard a late rig without simulating a defeat or consuming its reserved seat.
						player.Character=nil
						char:Destroy()
						return
					end
					local hum=char:FindFirstChildOfClass("Humanoid")
					if not hum or hum.Health<=0 then return end
					char:SetAttribute(Plan.DEPLOY_SHIELD_PENDING,true)
					deployed=true
					CrewArt.mount(char)
				end)
				loading[player] = nil
				if player.Parent==Players then
					player:SetAttribute(WatchPlan.DEFERRED_ATTRIBUTE,not deployed and true or nil)
					player:SetAttribute("IYSurvivalDeploying",nil)
				end
			end)
		elseif not loading[player] and hum and hum.Health>0 then
			CrewArt.mount(player.Character)
		end
	end
	members = nextMembers
	publishTeamSize()
end

local function deployFirstWave(minimum)
	minimum = minimum or 1
	local deadline = workspace:GetServerTimeNow()+Plan.DEPLOY_TIMEOUT
	status("WAITING","DEPLOY",1,0,deadline)
	preparePlayers(true)
	while true do
		local now = workspace:GetServerTimeNow()
		local ready = #living()
		local step = Plan.deploymentStep(ready>=minimum and ready or 0,#Players:GetPlayers(),now,deadline)
		if step == "READY" then return true end
		if step ~= "LOADING" then return false end
		task.wait(.25)
	end
end

local spawnOverlap = OverlapParams.new()
spawnOverlap.RespectCanCollide = true
spawnOverlap.MaxParts = 1
local function spawnPosition(team, recovering, pattern, lastFrontPoint)
	local ranked = {}
	local center=Vector3.zero
	local previous=nil
	if pattern=="SPLIT" and lastFrontPoint and not recovering and #team>0 then
		for _,t in ipairs(team) do center+=t.root.Position end
		center/= #team
		previous=Plan.routeSector(lastFrontPoint.X-center.X,lastFrontPoint.Z-center.Z)
	end
	for advance = 1,#pads do
		local index = (cursor+advance-1) % #pads+1
		local pos = pads[index]
		local nearest = math.huge
		for _, t in ipairs(team) do
			nearest = math.min(nearest,(t.root.Position-pos).Magnitude)
		end
		local score = Plan.spawnScore(nearest)
		if score and (not recovering or nearest >= 30) then
			local repeated = index == cursor and 8 or 0
			local preferred = recovering and math.abs(nearest-(Plan.NAV_VISIBLE_LIMIT+6)) or score
			local offset = previous and Plan.spawnDirectionPenalty(pattern,previous,
				Plan.routeSector(pos.X-center.X,pos.Z-center.Z)) or 0
			table.insert(ranked,{index=index,score=preferred+repeated+offset,advance=advance})
		end
	end
	table.sort(ranked,function(a,b)
		if a.score == b.score then return a.advance < b.advance end
		return a.score < b.score
	end)
	local sight
	if recovering then
		local ignore = {folder}
		for _, t in ipairs(team) do table.insert(ignore,t.character) end
		sight = RaycastParams.new()
		sight.FilterType = Enum.RaycastFilterType.Exclude
		sight.FilterDescendantsInstances = ignore
		sight.IgnoreWater, sight.RespectCanCollide = true,true
	end
	for order, candidate in ipairs(ranked) do
		if recovering and order > 10 then break end
		local pos = pads[candidate.index]
		if #workspace:GetPartBoundsInBox(
			CFrame.new(pos + Vector3.new(0,.65,0)),Vector3.new(4.9,6.9,4.9),spawnOverlap) == 0 then
			local hidden = true
			if recovering then
				for _, t in ipairs(team) do
					local origin = t.root.Position + Vector3.new(0,1.4,0)
					local delta = pos + Vector3.new(0,1.4,0)-origin
					local blocked = delta.Magnitude < Plan.NAV_VISIBLE_LIMIT
						and workspace:Raycast(origin,delta,sight) ~= nil
					if not Plan.safeReentry(delta.Magnitude,blocked) then hidden=false; break end
				end
			end
			if hidden then
				cursor = candidate.index
				return pos
			end
		end
	end
end

local function planRoute(enemy, dest, now)
	if enemy.busy or pathJobs >= 2 or now < enemy.pathAt then return end
	enemy.pathAt = now + 1.9
	enemy.busy = true
	local version = enemy.routeVersion
	pathJobs += 1
	task.spawn(function()
		local ok, waypoints = pcall(function()
			local path = Pathfinding:CreatePath({AgentRadius=1.6, AgentHeight=5, AgentCanJump=true, WaypointSpacing=4})
			path:ComputeAsync(enemy.root.Position,dest)
			if path.Status == Enum.PathStatus.Success then return path:GetWaypoints() end
		end)
		pathJobs -= 1
		enemy.busy = false
		if enemy.model.Parent ~= folder or enemy.routeVersion ~= version then return end
		if ok and waypoints and #waypoints >= 2 then
			enemy.waypoints, enemy.step = waypoints, 2
		else
			enemy.waypoints = nil
		end
	end)
end

local function noteProgress(enemy, now, distance)
	enemy.lastProgress, enemy.bestDistance, enemy.retried = now,distance,false
end

local function resetRoute(enemy)
	enemy.routeVersion = (enemy.routeVersion or 0)+1
	enemy.pathAt,enemy.waypoints,enemy.step = 0,nil,nil
	YardNav.clear(enemy)
end

local function recoverMovement(enemy, best, distance, team, now)
	if distance < enemy.bestDistance-2.5 then
		noteProgress(enemy,now,distance)
	end
	local lastHit = enemy.model:GetAttribute("IronYardLastHitTime") or -math.huge
	local action = Plan.navRecovery(now,enemy.lastProgress,enemy.retried,lastHit)
	if action == "REROUTE" then
		enemy.retried = true
		resetRoute(enemy)
	elseif action == "RECOVER" and now >= nextReentryAt then
		-- One search per second across the server. Preserve the same enemy,
		-- health, type and kill count; no free eliminations for navigation.
		nextReentryAt = now+1
		local pos = spawnPosition(team,true)
		if pos then
			resetRoute(enemy)
			enemy.humanoid:MoveTo(enemy.root.Position)
			enemy.root.AssemblyLinearVelocity = Vector3.zero
			enemy.root.AssemblyAngularVelocity = Vector3.zero
			local groundOffset = (enemy.spec.scale-1)*3
			enemy.model:PivotTo(CFrame.new(pos+Vector3.new(0,groundOffset,0)))
			enemy.humanoid:MoveTo(enemy.root.Position)
			noteProgress(enemy,now,math.huge)
			waveReentries += 1
			workspace:SetAttribute("IYSurvivalReentries",waveReentries)
			return true
		end
	end
	return false
end

local function hasSight(enemy, candidate)
	local params = enemy.sight
	params.FilterDescendantsInstances = {folder, candidate.character}
	local from = enemy.head.Position
	return not workspace:Raycast(from,candidate.root.Position-from,params)
end

local function updateEnemy(enemy, team, now)
	local spec = enemy.spec
	local speed = Modules.slowedSpeed(spec.speed,now,enemy.model:GetAttribute("IYFrostUntil"))
	local frostUntil
	speed,frostUntil=Defense.speed(spec,enemy.root.Position,now,speed)
	if enemy.humanoid.WalkSpeed~=speed then enemy.humanoid.WalkSpeed=speed end
	local distraction,lureUntil=Defense.distraction(spec,enemy.root.Position,now,enemy.windupUntil)
	-- Publish only transitions so presentation follows actual server decisions.
	if enemy.fieldFrostUntil~=frostUntil then
		enemy.fieldFrostUntil=frostUntil
		enemy.model:SetAttribute("TZFieldFrostUntil",frostUntil)
	end
	if enemy.lureUntil~=lureUntil then
		enemy.lureUntil=lureUntil
		enemy.model:SetAttribute("TZLuredUntil",lureUntil)
	end
	if distraction then
		if not enemy.distracted then resetRoute(enemy) end
		enemy.distracted=true
		noteProgress(enemy,now,math.huge)
		enemy.humanoid:MoveTo(distraction)
		return
	elseif enemy.distracted then
		enemy.distracted=nil
		resetRoute(enemy)
		noteProgress(enemy,now,math.huge)
		enemy.humanoid:MoveTo(enemy.root.Position)
	end
	local best, distance, locked, current, currentDistance = nil, math.huge, nil, nil, math.huge
	for _, t in ipairs(team) do
		if not rescue:isDown(t.player) and t.humanoid.Health > 0 then
			if t.character == enemy.attackTarget then locked = t end
			local d = (t.root.Position - enemy.root.Position).Magnitude
			if t.character == enemy.followed then current, currentDistance = t, d end
			if d < distance then best, distance = t, d end
		end
	end
	if current and currentDistance <= distance + 8 then best,distance = current,currentDistance end
	local direct = best and hasSight(enemy,best)
	if (spec.shockwave and Shockwave.update(enemy,team,best,direct,now,rescue))
		or (spec.fracture and Fracture.update(enemy,team,best,direct,now,rescue)) then
		-- An intentional wind-up must never look like stuck navigation.
		noteProgress(enemy,now,distance)
		return
	end
	local target = enemy.windupUntil and locked or (not enemy.windupUntil and best or nil)
	local inReach = target ~= nil and (target.root.Position-enemy.root.Position).Magnitude <= 5
		and ((target == best and direct) or (target ~= best and hasSight(enemy,target)))
	local untilTime, ready, action = Plan.attackStep(
		now,inReach,enemy.windupUntil,enemy.attackAt,spec.windup,spec.attackDelay)
	enemy.windupUntil,enemy.attackAt = untilTime,ready
	if action == "TELEGRAPH" then
		enemy.attackTarget = target.character
		noteProgress(enemy,now,distance)
		enemy.model:SetAttribute("IYAttackWindupAt",now)
		enemy.model:SetAttribute("IYAttackWindupUntil",untilTime)
		enemy.humanoid:MoveTo(enemy.root.Position)
		return
	elseif action == "WAIT" then
		return
	elseif action == "STRIKE" or action == "MISS" then
		enemy.attackTarget = nil
		enemy.model:SetAttribute("IYAttackWindupUntil",nil)
		enemy.model:SetAttribute("IYAttackSwingAt",now)
		if action == "STRIKE" and target then
			local protection = target.character:GetAttribute("NeonSpawnProtectedUntil")
			if type(protection) ~= "number" or now >= protection then rescue:hit(target,spec.damage,now) end
		end
		return
	end
	if not best then return end
	if enemy.followed~=best.character then
		enemy.followed=best.character
		resetRoute(enemy)
		noteProgress(enemy,now,distance)
	end
	local movementDirect=direct and math.abs(enemy.root.Position.Y-best.root.Position.Y)<4
		and now-enemy.lastProgress<2.1
	local detour,passedPoint=YardNav.advance(enemy,best,now,movementDirect)
	if passedPoint then noteProgress(enemy,now,math.min(distance,enemy.bestDistance)) end
	if recoverMovement(enemy,best,distance,team,now) then return end
	if detour and enemy.yardRoute then
		enemy.waypoints=nil
		enemy.humanoid:MoveTo(detour)
	elseif movementDirect then
		enemy.waypoints = nil
		enemy.humanoid:MoveTo(best.root.Position)
	else
		planRoute(enemy,best.root.Position,now)
		local point = enemy.waypoints and enemy.waypoints[enemy.step]
		if point then
			local delta=point.Position-enemy.root.Position
			if YardPolicy.arrived(delta.X,delta.Y,delta.Z) then
				enemy.step += 1
				noteProgress(enemy,now,math.min(distance,enemy.bestDistance))
				point = enemy.waypoints[enemy.step]
			end
		end
		if point then
			if point.Action == Enum.PathWaypointAction.Jump then enemy.humanoid.Jump = true end
			enemy.humanoid:MoveTo(point.Position)
		end
	end
end

local function clearEnemies()
	workspace:SetAttribute("TZHordeFront",nil)
	workspace:SetAttribute(Plan.BOSS_HEALTH_ATTRIBUTE,nil)
	workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil)
	workspace:SetAttribute("IYPhaseWarningUntil",nil)
	workspace:SetAttribute("IYPhaserArrivalUntil",nil)
	workspace:SetAttribute("IYBreakerArrivalUntil",nil)
	for _, enemy in ipairs(enemies) do enemy.model:Destroy() end
	enemies = {}
end

local function createFieldDrop(wave,kills,enemy,now,team)
	local kind=enemy.spec.kind
	if kills~=6 and kills~=14 and kind~="BREAKER" and kind~="PHASER" then return end
	local healthNeed,armorNeed=0,0
	for _,t in ipairs(team) do
		healthNeed+=1-t.humanoid.Health/t.humanoid.MaxHealth
		armorNeed+=1-(t.player:GetAttribute("IYSurvivalArmor") or 0)/Plan.ARMOR_CAPACITY
	end
	local reward,boss=Supply.afterKill(wave,kills,kind,healthNeed,armorNeed)
	if reward and enemy.model.Parent==folder and enemy.root.Position.Y>-20 then
		Drops.spawn(enemy.root.Position,reward,boss,now,living)
	end
end

local function runWave(wave, spec)
	Drops.clear()
	local spawned, nextSpawn, kills = 0, 0, 0
	local remount={}
	local pattern=Plan.wavePattern(wave)
	local lastFrontPoint,publishedFront,publishedBoss
	workspace:SetAttribute("TZHordeFront",nil)
	workspace:SetAttribute(Plan.BOSS_HEALTH_ATTRIBUTE,nil)
	workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil)
	rescue:beginWave()
	waveReentries, nextReentryAt = 0,0
	workspace:SetAttribute("IYSurvivalReentries",0)
	workspace:SetAttribute("IYBreakerArrivalUntil",nil)
	workspace:SetAttribute("IYPhaserArrivalUntil",nil)
	workspace:SetAttribute("IYPhaseWarningUntil",nil)
	local waveStart=workspace:GetServerTimeNow()
	local deadline = waveStart+Plan.TIME_LIMIT
	for _,member in ipairs(living()) do Plan.armDeploymentShield(member.character,waveStart) end
	status("LIVE","WAVE",wave,spec.enemies,deadline)
	-- Offline Studio acceptance fixture only, once at the start of the run.
	if scenarioRun and scenarioRun.rescue and not scenarioRun.rescueSeeded and RunService:IsStudio() then
		local team=living()
		if #team>=2 then
			scenarioRun.rescueSeeded=true
			table.sort(team,function(a,b) return a.player.UserId<b.player.UserId end)
			local target=team[1]
			rescue:hit(target,target.humanoid.MaxHealth*2,workspace:GetServerTimeNow())
		end
	end
	while true do
		local now = workspace:GetServerTimeNow()
		rescue:tick(now)
		local team = living()
		local failure = Plan.waveFailure(#team,now,deadline)
		if failure then
			local left = spec.enemies-spawned+#remount
			local boss
			for _, enemy in ipairs(enemies) do
				if enemy.humanoid.Health > 0 then
					left+=1
					if enemy.model.Parent==folder and enemy.root.Position.Y>=-20 then
						if enemy.spec.fracture then boss="PHASER"
						elseif enemy.spec.shockwave then boss="BREAKER" end
					end
				end
			end
			workspace:SetAttribute(Plan.BOSS_HEALTH_ATTRIBUTE,nil)
			workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil)
			return false,failure,left,boss
		end
		local bossHealth
		for i = #enemies,1,-1 do
			local e = enemies[i]
			if e.humanoid.Health <= 0 then
				kills+=1
				createFieldDrop(wave,kills,e,now,team)
				if e.spec.fracture then workspace:SetAttribute("IYPhaseWarningUntil",nil) end
				if e.spec.fracture or e.spec.shockwave then workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil) end
				e.model:Destroy()
				table.remove(enemies,i)
			elseif e.model.Parent ~= folder or e.root.Position.Y < -20 then
				-- Disappearing rigs do not award kills or clear a wave.
				if e.spec.fracture then workspace:SetAttribute("IYPhaseWarningUntil",nil) end
				if e.spec.fracture or e.spec.shockwave then workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil) end
				e.model:Destroy()
				table.remove(enemies,i)
				-- Restore the same slot instead of rewinding the global schedule.
				-- A missing ordinary rig must never generate a second boss.
				table.insert(remount,e.ordinal)
			else
				updateEnemy(e,team,now)
				if e.spec.fracture or e.spec.shockwave then
					bossHealth=Plan.bossHealth(wave,e.spec.kind,e.humanoid.Health,e.humanoid.MaxHealth)
				end
			end
		end
		if bossHealth~=publishedBoss then
			publishedBoss=bossHealth
			workspace:SetAttribute(Plan.BOSS_HEALTH_ATTRIBUTE,bossHealth)
		end
		if spawned == spec.enemies and #enemies == 0 and #remount==0 then return true end
		if (spawned < spec.enemies or #remount>0) and #enemies < spec.activeCap and now >= nextSpawn then
			local retry=remount[1]
			local ordinal=retry or spawned+1
			local nextGroup=pattern=="SPLIT" and not retry
			local pos = spawnPosition(team,false,pattern,nextGroup and lastFrontPoint or nil)
			nextSpawn = now+(pos and Plan.spawnCadence(pattern,ordinal,spec.spawnDelay) or spec.spawnDelay)
			if pos then
				serial += 1
				local e = Rig.create(folder,pos,Plan.enemyFor(wave,ordinal,spec),serial)
				e.ordinal=ordinal
				if nextGroup then lastFrontPoint=pos end
				e.sight = RaycastParams.new()
				e.sight.FilterType = Enum.RaycastFilterType.Exclude
				e.sight.RespectCanCollide, e.sight.IgnoreWater = true, true
				table.insert(enemies,e)
				if nextGroup and #team>0 then
					local x,z=0,0
					for _,member in ipairs(team) do
						x+=member.root.Position.X
						z+=member.root.Position.Z
					end
					local cue=HordeFront.record(publishedFront,now,wave,pos.X,pos.Z,x/#team,z/#team)
					if cue then
						publishedFront=cue
						workspace:SetAttribute(HordeFront.ATTRIBUTE,HordeFront.encode(cue))
					end
				end
				if e.spec.kind=="BREAKER" then
					workspace:SetAttribute("IYBreakerArrivalUntil",now+4)
				elseif e.spec.kind=="PHASER" then
					workspace:SetAttribute("IYPhaserArrivalUntil",now+5)
				end
				if retry then table.remove(remount,1) else spawned+=1 end
			end
		end
		local left = spec.enemies - spawned + #remount + #enemies
		if workspace:GetAttribute("IYSurvivalRemaining") ~= left then
			workspace:SetAttribute("IYSurvivalRemaining",left)
		end
		task.wait(.27)
	end
end

local function validInteraction(player, object)
	local phase = workspace:GetAttribute("NeonMatchPhase")
	if members[player] ~= true or loading[player] or rescue:isDown(player)
		or (phase ~= "LIVE" and phase ~= "COUNTDOWN") then return nil end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return nil end
	local offset = object.Position-root.Position
	if offset.Magnitude > 9.5 then return nil end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = {ch,folder}
	ray.RespectCanCollide, ray.IgnoreWater = true,true
	if offset.Magnitude >= .001 and workspace:Raycast(root.Position,offset,ray) then return nil end
	return hum
end

local function refreshPower()
	local count = Plan.relayCount(relayMask)
	workspace:SetAttribute("IYSurvivalPowerCount",count)
	Defense.setPowered(count==2)
	workspace:SetAttribute("IYSurvivalRelayMask",relayMask)
	if Gate.setPowered(count==2,relayMask) then
		-- Let active enemies recalculate instead of following a stale detour.
		for _, enemy in ipairs(enemies) do
			resetRoute(enemy)
		end
	end
	for index, relay in ipairs(relays) do
		local lit = relayMask == index or relayMask == 3
		relay.prompt.Enabled = not lit
		relay.lamp.Enabled = lit
		if relay.setModel then relay.setModel(lit and "ARMED" or "LOCKED") end
		relay.setLandmark(lit)
		relay.lampPart.Color = lit and Color3.fromRGB(102,234,189) or Color3.fromRGB(233,135,58)
		relay.label.Text = ("RELAIS %s / RELAY %s · %s"):format(
			index == 1 and "A" or "B",index == 1 and "A" or "B",lit and "ON" or "OFF")
	end
	for kind, view in pairs(stationPrompts) do
		local cost = Plan.supplyPrice(kind,relayMask) .. " PTS"
		view.prompt.ActionText = view.action .. " · " .. cost
		view.setPlate(cost)
	end
end

local function createStation(config)
	local station = Instance.new("Part")
	station.Name = config.name
	station.Anchored, station.CanCollide, station.CanTouch, station.CanQuery = true,false,false,false
	station.Material, station.Color = Enum.Material.Metal, config.color
	station.Size, station.Position = Vector3.new(4.5,3,2), config.position
	local price = config.price or Plan.supplyPrice(config.kind,relayMask)
	local rackDesign=config.kit and RackSign.get(config.kit)
	local setPlate
	if rackDesign then
		station.Transparency,station.CastShadow=1,false
		Wayfinding.rack(station,rackDesign,config.code,config.plate,price .. " PTS")
		station:SetAttribute("TZVisualState","RACK_ORIGINAL")
	else
		local assetKind = config.kind or "SUPPLY"
		local apply = ObjectiveArt.mount(assetKind,station,CFrame.new(station.Position-Vector3.new(0,station.Size.Y/2,0)))
		if apply then
			station.Transparency,station.CastShadow=1,false
			-- Shared lamp colors identify service type, not a particular player's balance.
			apply(assetKind=="SUPPLY" and "OPEN" or "ARMED")
			setPlate = Wayfinding.stationPlate(station,config.code,config.plate,price .. " PTS",config.accent)
		else
			setPlate = Wayfinding.plate(station,config.code,config.plate,price .. " PTS",config.accent)
		end
		station:SetAttribute("TZVisualState",apply and "MOUNTED" or "NATIVE_FALLBACK")
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ObjectText = config.prompt, config.label
	prompt.MaxActivationDistance, prompt.HoldDuration, prompt.RequiresLineOfSight = 9,StationOffer.HOLD,true
	prompt.Parent = station
	if config.price then
		prompt.ActionText = config.action .. " · " .. config.price .. " PTS"
	else
		stationPrompts[config.kind] = {prompt=prompt,action=config.action,setPlate=setPlate}
	end
	local quotes=setmetatable({}, {__mode="k"})
	local lastNotice=setmetatable({}, {__mode="k"})
	local kitAttr=config.kit and Plan.kitAttribute(config.kit)
	station:SetAttribute("TZStationOfferKind",config.kind)
	station:SetAttribute("TZRackOfferId",config.kit)
	local function estimate(player,hum,points)
		if not hum then return nil end
		if kitAttr then return RackOffer.get(config.kit,player:GetAttribute(kitAttr)==true,points) end
		return StationOffer.get(config.kind,relayMask,hum.Health,hum.MaxHealth,
			player:GetAttribute("IYSurvivalArmor") or 0,points)
	end
	local function notice(player,tag,current,gain,balance,now)
		if kitAttr then
			player:SetAttribute(RackOffer.ATTRIBUTE,RackOffer.encode(config.kit,tag,now))
		else
			player:SetAttribute(StationOffer.ATTRIBUTE,StationOffer.encode(config.kind,tag,current.cost,gain,balance,now))
		end
	end
	prompt.PromptButtonHoldBegan:Connect(function(player)
		quotes[player]=nil
		local hum=validInteraction(player,station)
		local quote=estimate(player,hum,player:GetAttribute("IYSurvivalPoints") or 0)
		if quote then
			quote.identity,quote.at=hum,workspace:GetServerTimeNow()
			quotes[player]=quote
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		local quote=quotes[player]
		if quote and not quote.release then quote.release=workspace:GetServerTimeNow() end
	end)
	prompt.Triggered:Connect(function(player)
		local held=quotes[player]
		quotes[player]=nil
		local hum=validInteraction(player,station)
		if not hum then return end
		local points=player:GetAttribute("IYSurvivalPoints") or 0
		local current=estimate(player,hum,points)
		if not current then return end
		local now=workspace:GetServerTimeNow()
		local tag=StationOffer.verify(held,current,hum,now)
		if tag~="PAID" then
			if (tag=="CHANGED" or tag=="RETRY") and now-(lastNotice[player] or -math.huge)>=.55 then
				lastNotice[player]=now
				notice(player,tag,current,0,points,now)
			end
			return
		end
		local gain
		local balance=points-current.cost
		if kitAttr then
			player:SetAttribute("IYSurvivalPoints",balance)
			player:SetAttribute(kitAttr,true)
			gain=1
		else
			local before=config.kind=="AID" and hum.Health or (player:GetAttribute("IYSurvivalArmor") or 0)
			config.grant(player,hum)
			local after=config.kind=="AID" and hum.Health or (player:GetAttribute("IYSurvivalArmor") or 0)
			if after<=before then return end
			gain=after-before
			player:SetAttribute("IYSurvivalPoints",balance)
		end
		notice(player,"PAID",current,gain,balance,now)
	end)
	station.Parent = workspace
end

local function createStations()
	createStation({
		kind="AID", name="Survival aid station", prompt="AidStation", label="POSTE DE SOINS / AID STATION",
		action="Soins / Heal", code="01  +", plate="SOINS / AID", accent=Color3.fromRGB(132,232,177),
		color=Color3.fromRGB(72,108,90), position=Vector3.new(Muster.AID.x,1.5,Muster.AID.z),
		grant=function(_,hum) hum.Health=math.min(hum.MaxHealth,hum.Health+Plan.AID_HEAL) end,
	})
	createStation({
		kind="ARMOR", name="Survival armor station", prompt="ArmorStation", label="PROTECTION / ARMOR",
		action="Protection / Armor", code="02  ◆", plate="ARMURE / ARMOR", accent=Color3.fromRGB(147,196,255),
		color=Color3.fromRGB(64,88,133), position=Vector3.new(Muster.ARMOR.x,1.5,Muster.ARMOR.z),
		grant=function(player) player:SetAttribute("IYSurvivalArmor",Plan.ARMOR_CAPACITY) end,
	})
end

local function createKitRacks()
	local racks = RackSign.order()
	for index, id in ipairs(racks) do
		local item = Plan.stock(id)
		createStation({
			kit=id, name="Survival equipment "..id, prompt="EquipmentRack", label=RackOffer.name(id),
			action="Débloquer / Unlock", price=item.price,
			code=("CASIER / RACK %02d"):format(index), plate=string.upper(RackOffer.name(id)), accent=Color3.fromRGB(239,190,115),
			color=Color3.fromRGB(105,86,57), position=Vector3.new((index-3)*Muster.KIT.spacing,1.5,Muster.KIT.z),
		})
	end
end

local function createRelays()
	for i, point in ipairs(Muster.RELAYS) do
		local pos=Vector3.new(point.x,2,point.z)
		local index = i
		local relay = Instance.new("Part")
		relay.Name,relay.Size,relay.Position = "Survival relay "..index,Vector3.new(2.4,4,1.5),pos
		relay.Material,relay.Color = Enum.Material.Metal,Color3.fromRGB(52,62,69)
		relay.Anchored,relay.CanCollide,relay.CanTouch,relay.CanQuery = true,false,false,false
		local lampPart = Instance.new("Part")
		lampPart.Name,lampPart.Size,lampPart.Position = "Relay indicator",Vector3.new(1.7,.45,.6),pos+Vector3.new(0,1.25,-.68)
		lampPart.Material = Enum.Material.Neon
		lampPart.Anchored,lampPart.CanCollide,lampPart.CanTouch,lampPart.CanQuery = true,false,false,false
		lampPart.Parent = relay
		local lamp = Instance.new("PointLight")
		lamp.Color,lamp.Brightness,lamp.Range,lamp.Shadows = Color3.fromRGB(102,234,189),.6,14,false
		lamp.Parent = lampPart
		local tag = Instance.new("BillboardGui")
		tag.StudsOffsetWorldSpace,tag.Size,tag.MaxDistance = Vector3.new(0,2.4,0),UDim2.fromOffset(168,25),20
		tag.Adornee,tag.Parent = relay,relay
		local label = Instance.new("TextLabel")
		label.Size,label.BackgroundTransparency,label.TextColor3 = UDim2.fromScale(1,1),.2,Color3.fromRGB(244,235,214)
		label.BackgroundColor3,label.Font,label.TextSize = Color3.fromRGB(23,31,34),Enum.Font.GothamBold,13
		label.Parent = tag
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = index == 1 and "RELAIS A / RELAY A" or "RELAIS B / RELAY B"
		prompt.ActionText,prompt.MaxActivationDistance,prompt.HoldDuration = "Rétablir / Restore",9,1.1
		prompt.RequiresLineOfSight,prompt.Parent = true,relay
		local setModel=ObjectiveArt.mount("RELAY",relay,CFrame.new(pos-Vector3.new(0,relay.Size.Y/2,0)))
		relay:SetAttribute("TZVisualState",setModel and "MOUNTED" or "NATIVE_FALLBACK")
		if setModel then relay.Transparency,relay.CastShadow,lampPart.Transparency=1,false,1 end
		local setLandmark=RelayLandmark.mount(relay,index)
		relays[index] = {prompt=prompt,lamp=lamp,lampPart=lampPart,label=label,setModel=setModel,setLandmark=setLandmark}
		prompt.Triggered:Connect(function(player)
			if not validInteraction(player,relay) then return end
			local nextMask = Plan.activateRelay(relayMask,index)
			if nextMask ~= relayMask then
				relayMask = nextMask
				RunStats.note(player,"relays")
				refreshPower()
				workspace:SetAttribute("TZGridPulse",GridView.encode(index,relayMask,workspace:GetServerTimeNow()))
			end
		end)
		relay.Parent = workspace
	end
end

local function rewardWave(wave)
	local bonus = Plan.clearBonus(wave)
	for _, t in ipairs(living()) do
		local player = t.player
		if not scenarioRun then Records.note(player,wave,false) end
		ModuleService.waveClear(player)
		player:SetAttribute("IYSurvivalLastWaveAward",bonus)
		player:SetAttribute("IYSurvivalLastClearedWave",wave)
		player:SetAttribute("IYSurvivalPoints",(player:GetAttribute("IYSurvivalPoints") or 0)+bonus)
	end
end

local function inEvacuation(root)
	local delta = root.Position - evacPad.Position
	return Plan.evacuationContains(delta.X,delta.Y,delta.Z)
end

local function closeStayVote()
	staying=nil
	for player in pairs(stayingPlayers) do
		player:SetAttribute("TZStayVote",nil)
	end
	table.clear(stayingPlayers)
	workspace:SetAttribute("TZStayToken",nil)
	workspace:SetAttribute("TZStayReady",0)
	workspace:SetAttribute("TZStayHoldUntil",nil)
end

local function createStayRemote()
	local remote=Instance.new("RemoteEvent")
	remote.Name="SurvivalStayVote"
	remote.OnServerEvent:Connect(function(player,token,wanted)
		local now=workspace:GetServerTimeNow()
		if type(token)~="number" or type(wanted)~="boolean"
			or workspace:GetAttribute("IYSurvivalStage")~="EXTRACT"
			or not StayVote.open(staying,now,evacArmed) or token~=staying.token then return end
		if StayVote.toggle(staying,living(),player,token,wanted,now,evacArmed) then
			if wanted then stayingPlayers[player]=true else stayingPlayers[player]=nil end
			player:SetAttribute("TZStayVote",wanted and token or nil)
		end
	end)
	remote.Parent=ReplicatedStorage
end

local function updateStayVote(team,now)
	if not staying then return false end
	local ready,deadline,advance=StayVote.evaluate(staying,team,now,evacArmed)
	local stale={}
	for player in pairs(stayingPlayers) do
		if not staying.votes[player] then table.insert(stale,player) end
	end
	for _,player in ipairs(stale) do
		stayingPlayers[player]=nil
		player:SetAttribute("TZStayVote",nil)
	end
	workspace:SetAttribute("TZStayReady",ready)
	workspace:SetAttribute("TZStayHoldUntil",deadline)
	return advance
end

local function createEvacuation()
	evacPad = Instance.new("Part")
	evacPad.Name = "Survival extraction zone"
	evacPad.Shape, evacPad.Material = Enum.PartType.Cylinder,Enum.Material.Neon
	evacPad.Color = Color3.fromRGB(102,224,193)
	evacPad.Size = Vector3.new(.12,Plan.EVACUATION_RADIUS*2,Plan.EVACUATION_RADIUS*2)
	evacPad.CFrame = CFrame.new(Muster.BEACON.x,.08,Muster.BEACON.z) * CFrame.Angles(0,0,math.pi/2)
	evacPad.Anchored,evacPad.CanCollide,evacPad.CanTouch,evacPad.CanQuery = true,false,false,false
	evacPad.Transparency,evacPad.CastShadow = 1,false
	local setMarkers = Wayfinding.extraction(evacPad,Plan.EVACUATION_RADIUS)
	local setBeacon = ObjectiveArt.mount("BEACON",evacPad,CFrame.new(evacPad.Position))
	evacPad:SetAttribute("TZVisualState",setBeacon and "MOUNTED" or "NATIVE_FALLBACK")
	showEvacMarkers = function(state)
		setMarkers(state)
		if setBeacon then setBeacon(state) end
	end
	showEvacMarkers("OFF")
	showEvacBoard = EvacBoard.mount(evacPad,Plan.EVACUATION_RADIUS)
	showEvacBoard("OFF")
	evacPrompt = Instance.new("ProximityPrompt")
	evacPrompt.Name,evacPrompt.ObjectText = "ArmExtraction","BALISE / EXTRACTION BEACON"
	evacPrompt.ActionText,evacPrompt.HoldDuration = "Extraire / Extract",EvacView.ARM_HOLD
	evacPrompt.MaxActivationDistance,evacPrompt.Enabled = Plan.EVACUATION_RADIUS,false
	local mount = Instance.new("Attachment")
	mount.Name = "BeaconPromptMount"
	mount.Position = Vector3.new(2.5,0,0)
	mount.Parent = evacPad
	evacPrompt.Parent = mount
	evacPrompt.Triggered:Connect(function(player)
		local now=workspace:GetServerTimeNow()
		if evacArmed or workspace:GetAttribute("IYSurvivalStage")~="EXTRACT"
			or not EvacView.canArm(now,evacDeadline,Plan.EVACUATION_HOLD) then return end
		for _, t in ipairs(living()) do
			if t.player == player and inEvacuation(t.root) then
				evacArmed = true
				closeStayVote()
				evacPrompt.Enabled = false
				evacPad.Transparency = .36
				showEvacMarkers("ARMED")
				showEvacBoard("ARMED")
				workspace:SetAttribute("IYSurvivalEvacArmed",true)
				workspace:SetAttribute("TZExtractArmedAt",now)
				return
			end
		end
	end)
	evacPad.Parent = workspace
end

local function offerEvacuation(wave)
	workspace:SetAttribute("TZEvacConfirmedAt",nil)
	workspace:SetAttribute(EvacView.STAY_RECEIPT,nil)
	workspace:SetAttribute("TZEvacRoster",nil)
	local teamAtStart = living()
	local farthest = 0
	for _, member in ipairs(teamAtStart) do
		local delta = member.root.Position-evacPad.Position
		farthest = math.max(farthest, math.sqrt(delta.X*delta.X+delta.Z*delta.Z))
	end
	local deadline = workspace:GetServerTimeNow()+Plan.evacuationWindow(farthest)
	evacDeadline,evacArmed = deadline,false
	evacPad.Transparency,evacPrompt.Enabled = .58,true
	showEvacMarkers("OPEN")
	showEvacBoard("OPEN")
	workspace:SetAttribute("IYSurvivalEvacArmed",false)
	workspace:SetAttribute("IYSurvivalEvacReady",0)
	workspace:SetAttribute("IYSurvivalEvacTotal",#teamAtStart)
	workspace:SetAttribute("IYSurvivalEvacHoldUntil",nil)
	status("COUNTDOWN","EXTRACT",wave,0,deadline)
	staySerial=(staySerial or 0)+1
	staying=StayVote.new(staySerial,deadline)
	workspace:SetAttribute("TZStayToken",staySerial)
	workspace:SetAttribute("TZStayReady",0)
	local since,evacuated,extracted,stayed
	local lastPresent,lastTotal=0,0
	local lastRoster
	local holdingTeam,holdingCount,publishedHold = {},0,nil
	while workspace:GetServerTimeNow() < deadline do
		local team = living()
		if #team == 0 then lastTotal=0; break end
		local present=0
		local inZone,statuses={},{}
		for _, t in ipairs(team) do
			local inside=inEvacuation(t.root)
			statuses[t.player.UserId]=inside
			if inside then present+=1; inZone[t.player]=true end
		end
		local roster=EvacView.encode(statuses)
		if lastRoster~=roster then
			lastRoster=roster
			workspace:SetAttribute("TZEvacRoster",roster)
		end
		lastPresent,lastTotal=present,#team
		workspace:SetAttribute("IYSurvivalEvacReady",present)
		workspace:SetAttribute("IYSurvivalEvacTotal",#team)
		local now=workspace:GetServerTimeNow()
		if not evacArmed then
			if updateStayVote(team,now) then
				stayed=true
				workspace:SetAttribute(EvacView.STAY_RECEIPT,EvacView.stayReceipt(wave+1,now))
				break
			end
			local armable=EvacView.canArm(now,deadline,Plan.EVACUATION_HOLD)
			if evacPrompt.Enabled~=armable then evacPrompt.Enabled=armable end
		end
		if since and not Plan.sameEvacuationTeam(team,holdingTeam,holdingCount) then since = nil end
		local previous = since
		since,evacuated = Plan.evacuationStep(evacArmed,present,#team,
			now,since,deadline)
		if since and not previous then
			table.clear(holdingTeam)
			holdingCount = #team
			for _, t in ipairs(team) do holdingTeam[t.player] = t.character end
		end
		local holdUntil = since and since+Plan.EVACUATION_HOLD
		if holdUntil ~= publishedHold then
			publishedHold = holdUntil
			workspace:SetAttribute("IYSurvivalEvacHoldUntil",holdUntil)
			evacPad.Transparency = holdUntil and .22 or .36
			showEvacMarkers(holdUntil and "HOLD" or "ARMED")
		end
		local boardState=EvacView.state("EXTRACT",evacArmed,holdUntil,nil,now,deadline,Plan.EVACUATION_HOLD)
		showEvacBoard(boardState,present,#team)
		if evacuated then extracted=inZone; break end
		task.wait(.20)
	end
	lastEvacOutcome=Debrief.evacMiss(extracted,stayed,evacArmed,lastPresent,lastTotal)
	lastEvacWave,lastEvacPresent,lastEvacTotal=wave,lastPresent,lastTotal
	closeStayVote()
	evacDeadline,evacArmed = nil,false
	evacPad.Transparency,evacPrompt.Enabled = 1,false
	showEvacMarkers("OFF")
	showEvacBoard("OFF")
	workspace:SetAttribute("IYSurvivalEvacArmed",false)
	workspace:SetAttribute("IYSurvivalEvacReady",0)
	workspace:SetAttribute("IYSurvivalEvacTotal",0)
	workspace:SetAttribute("IYSurvivalEvacHoldUntil",nil)
	workspace:SetAttribute("TZEvacRoster",nil)
	return extracted
end

local function publishMission(extracted,finished)
	if not mission then return end
	workspace:SetAttribute(Mission.ATTRIBUTE,Mission.encode(Mission.snapshot(mission.goal,mission.cleared,extracted,finished)))
end

local function finishMission(wave,extracted)
	if not mission then return end
	-- Keep the starting roster (plus anyone present at the outcome); no persistent history is added.
	for player in pairs(members) do mission.crew[player]=true end
	previousMission={wave=wave,goal=mission.goal,extracted=extracted,crew=mission.crew}
	publishMission(extracted and wave or nil,true)
end

local function publishDebrief(reason,wave,left,boss,crew)
	finishMission(wave,reason=="EXTRACTED")
	local downs,revives=RunStats.rescues()
	local kills,cleared,breakers,phasers=RunStats.teamProgress()
	workspace:SetAttribute(Debrief.ATTRIBUTE,
		Debrief.encode(reason,wave,left,relayMask,boss,lastEvacOutcome,lastEvacWave,crew,downs,revives,
			kills,cleared,breakers,phasers,lastEvacPresent,lastEvacTotal))
end

local function finishExtraction(wave,extracted)
	Drops.clear()
	-- Freeze the cohort at the authoritative hold tick. Never re-sample
	-- positions when preparing the report or writing records.
	local crew=0
	for player in pairs(extracted) do
		crew+=1
		if not scenarioRun then Records.note(player,wave,true) end
	end
	publishDebrief("EXTRACTED",wave,0,nil,crew)
	workspace:SetAttribute("TZEvacConfirmedAt",workspace:GetServerTimeNow())
	RunStats.finish(members,extracted)
	if not scenarioRun then Records.flushRound() end
	status("RESULTS","EXTRACTED",wave,0,Replay.open(members,Plan.RESTART))
	Replay.waitForNext()
end

function Service.start()
	if started then return end
	started = true
	workspace:SetAttribute("IronYardMatchMode","SURVIVAL")
	workspace:SetAttribute("IYStudioScenarioActive",nil)
	local preset = StudioScenario.select(RunService:IsStudio(),workspace:GetAttribute("IYStudioScenario"),
		workspace:GetAttribute("IYStudioMinimumPlayers"))
	folder = Instance.new("Folder")
	folder.Name = "IronYardSurvivalEnemies"
	folder.Parent = workspace
	rescue = Rescue.new(function(player) return player.Parent == Players and members[player] == true end,
		function(player)
			for _, t in ipairs(living()) do
				if t.player ~= player then return true end
			end
			return false
		end)
	Records.start()
	CrewArt.prepareView()
	require(script.Parent.SurvivalModuleArt).prepare()
	ModuleService.start()
	Replay.start()
	createStayRemote()
	createStations()
	createKitRacks()
	createRelays()
	local arena=workspace:FindFirstChild("NeonStrikeArena")
	local mountedDefenses=Defense.build(arena,validInteraction,living,Plan.ARMOR_CAPACITY,RunStats.note)
	require(script.Parent.SurvivalMusterArt).defenses(arena and arena:FindFirstChild("BRIEFING / rules sign"),mountedDefenses)
	refreshPower()
	createEvacuation()
	Players.PlayerAdded:Connect(function(player)
		registerJoin(player)
		publishTeamSize()
	end)
	local initial=Players:GetPlayers()
	table.sort(initial,function(a,b) return a.UserId<b.UserId end)
	for _,player in ipairs(initial) do registerJoin(player) end
	publishTeamSize()
	Players.PlayerRemoving:Connect(function(player)
		rescue:resolve(player,"leave")
		members[player],loading[player],joined[player] = nil,nil,nil
		publishTeamSize(player)
	end)
	task.spawn(function()
		local wave = 1
		while true do
			clearEnemies()
			if #Players:GetPlayers() == 0 then
				Drops.clear()
				wave = 1
				mission,previousMission=nil,nil
				workspace:SetAttribute(Mission.ATTRIBUTE,nil)
				status("WAITING","WAITING",0,0)
				task.wait(1)
			else
				if wave == 1 then
					scenarioRun = nil
					workspace:SetAttribute("IYStudioScenarioActive",nil)
					if preset and #Players:GetPlayers() < preset.minimum then
						workspace:SetAttribute("IYStudioScenarioActive",preset.name)
						status("WAITING","WAITING",0,0)
						task.wait(1)
						continue
					end
					relayMask = 0
					RunStats.resetTeam()
					lastEvacOutcome,lastEvacWave,lastEvacPresent,lastEvacTotal="NONE",0,0,0
					workspace:SetAttribute(Debrief.ATTRIBUTE,nil)
					workspace:SetAttribute("TZGridPulse",nil)
					workspace:SetAttribute(EvacView.STAY_RECEIPT,nil)
					refreshPower()
					if not deployFirstWave(preset and preset.minimum) then
						-- Character loading is not a loss or a record event.
						task.wait(1)
						continue
					end
					Records.beginRound()
					mission=nil
					workspace:SetAttribute(Mission.ATTRIBUTE,nil)
					if not preset then
						local crew=table.clone(members)
						mission={goal=Mission.target(previousMission,crew),cleared=0,crew=crew}
						publishMission(nil,false)
					end
					if preset then
						scenarioRun,preset = preset,nil
						wave = scenarioRun.wave
						workspace:SetAttribute("IYStudioScenarioActive",scenarioRun.name)
						local crew=living()
						table.sort(crew,function(a,b) return a.player.UserId<b.player.UserId end)
						for seat,t in ipairs(crew) do StudioScenario.seed(t.player,scenarioRun,seat) end
						if scenarioRun.extract then
							local extracted=offerEvacuation(wave)
							if extracted then finishExtraction(wave,extracted); wave = 1
							else wave += 1 end
							continue
						end
					end
				end
				status("COUNTDOWN","PREPARE",wave,0,workspace:GetServerTimeNow()+Plan.INTERMISSION)
				if wave > 1 then preparePlayers(false) end
				local moduleBreak = Modules.slot(wave)~=nil
				if not scenarioRun then
					for player in pairs(members) do
						if ModuleService.offerLate(player,wave) then moduleBreak=true end
					end
				end
				if moduleBreak then
					for _, t in ipairs(living()) do
						if Modules.slot(wave) and t.player:GetAttribute("IYSurvivalLastClearedWave")==wave-1 then ModuleService.offer(t.player,wave) end
					end
				end
				task.wait(Plan.INTERMISSION)
				if moduleBreak then ModuleService.closeOffers() end
				local team = living()
				if wave == 1 and #team == 0 then
					task.wait(1)
					continue
				end
				local ok, failure, left, boss
				if #team > 0 then
					ok,failure,left,boss = runWave(wave,Plan.forWave(wave,#team))
					Defense.phase(false)
				else
					failure = "TEAM_DOWN"
				end
				if ok then
					rescue:finish(true)
					RunStats.waveCleared()
					if mission then
						mission.cleared=wave
						publishMission(nil,false)
					end
					rewardWave(wave)
					local extracted=Plan.isEvacuationWave(wave) and offerEvacuation(wave)
					if extracted then
						finishExtraction(wave,extracted)
						wave = 1
					else
						wave += 1
					end
				else
					rescue:finish(false)
					RunStats.finish(members,nil)
					publishDebrief(failure,wave,left,boss,#team)
					if not scenarioRun then Records.flushRound() end
					clearEnemies()
					Drops.clear()
					status("RESULTS","DEFEAT",wave,left or 0,Replay.open(members,Plan.RESTART),failure)
					Replay.waitForNext()
					wave = 1
				end
			end
		end
	end)
end
return Service
