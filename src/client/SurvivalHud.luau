-- Survivor HUD; uses the same server clock as the wave director.
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalPlan)

local DefensePlan=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalDefensePlan)

local CrewRescue=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalCrewRescueView)

local Players=game:GetService("Players")
local EvacView=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalEvacView)
local StayVote=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalStayVote)
local FirstRun=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalFirstRunHints)
local WatchPlan=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalWatchPlan)
local HordeFront=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalHordeFront)
local StationOffer=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalStationOffer)
local RackOffer=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalRackOffer)
local RackGuide=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalRackGuide)
local Mission=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalMission)
local INCOMING={
	[0]={"Renforts dans le secteur","Reinforcements nearby"},
	{"Infectés devant","Infected ahead"},
	{"Infectés devant à droite","Infected ahead right"},
	{"Infectés à droite","Infected to the right"},
	{"Infectés derrière à droite","Infected behind right"},
	{"Infectés derrière","Infected behind"},
	{"Infectés derrière à gauche","Infected behind left"},
	{"Infectés à gauche","Infected to the left"},
	{"Infectés devant à gauche","Infected ahead left"},
}

local function incoming(wave,now,character,fr)
	local x,z=HordeFront.read(workspace:GetAttribute(HordeFront.ATTRIBUTE),wave,now)
	local root=x and character and character:FindFirstChild("HumanoidRootPart")
	local cam=workspace.CurrentCamera
	if not root or not cam then return nil end
	local right=cam.CFrame.RightVector
	local side=HordeFront.direction(x-root.Position.X,z-root.Position.Z,right.X,right.Z)
	return side and INCOMING[side][fr and 1 or 2] or nil
end

local UserInputService=game:GetService("UserInputService")

local WAIT={
	LOADING={"VOTRE OPÉRATEUR ARRIVE","DEPLOYING YOUR OPERATOR"},
	FULL={"ESCOUADE COMPLÈTE · EN ATTENTE","SQUAD FULL · QUEUED"},
	QUEUED={"EN FILE POUR UN RENFORT","QUEUED TO REINFORCE"},
	EXTRACT={"DÉPLOIEMENT APRÈS LA DÉCISION","DEPLOY AFTER THE EXTRACTION DECISION"},
	CHECKPOINT={"EN ATTENTE DU PROCHAIN DÉPLOIEMENT","WAITING FOR THE NEXT DEPLOYMENT"},
	DEFERRED={"DÉPLOIEMENT REPORTÉ · PLACE GARDÉE","DEPLOYMENT DEFERRED · SEAT HELD"},
	RETURN={"RETOUR SI L’ÉQUIPE TIENT","RETURN IF THE TEAM HOLDS"},
	JOIN={"ENTRÉE À LA PROCHAINE VAGUE SI L’ÉQUIPE TIENT","JOIN NEXT WAVE IF THE TEAM HOLDS"},
}

local function missingName(roster,ownId)
	local ids=EvacView.missing(roster,ownId)
	for _, id in ipairs(ids) do
		local teammate=Players:GetPlayerByUserId(id)
		if teammate then
			local name=teammate.DisplayName:gsub("%c","")
			local offset=utf8.offset(name,15)
			if offset then name=name:sub(1,offset-1).."…" end
			return name,#ids
		end
	end
	return nil,0
end

local Modules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalModules)

return function(parent, localPlayer, cycleKit, readAmmo)
	local label = Instance.new("TextLabel")
	label.Name = "SurvivalStatus"
	label.AnchorPoint = Vector2.new(.5,0)
	label.Position = UDim2.new(.5,0,0,28)
	label.Size = UDim2.new(.70,0,0,48)
	label.BackgroundColor3 = Color3.fromRGB(21,29,30)
	label.BackgroundTransparency = .12
	label.TextColor3 = Color3.fromRGB(255,217,144)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextWrapped = true
	label.ZIndex = 12
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 19
	constraint.MinTextSize = 10
	constraint.Parent = label
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = UDim.new(0,7)
	rounded.Parent = label
	label.Parent = parent

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local firstRun=FirstRun.new()
	local shownCue

	local fr = string.sub(string.lower(localPlayer.LocaleId),1,2) == "fr"
	local loadout = Instance.new("TextButton")
	loadout.Name = "SurvivalCycleKit"
	loadout.AnchorPoint = Vector2.new(1,0)
	loadout.Position = UDim2.new(1,-16,0,92)
	loadout.Size = UDim2.fromOffset(104,40)
	loadout.BackgroundColor3 = Color3.fromRGB(28,38,42)
	loadout.TextColor3 = Color3.fromRGB(255,235,194)
	loadout.Text = fr and "ARME SUIV." or "NEXT WEAPON"
	loadout.TextSize,loadout.Font,loadout.ZIndex = 13,Enum.Font.GothamBold,12
	loadout.Parent = parent
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0,7)
	buttonCorner.Parent = loadout
	loadout.Activated:Connect(cycleKit)
	-- A separate prepare-only control: cycling this never changes equipment or sends a purchase.
	local racks=loadout:Clone()
	racks.Name,racks.Position,racks.Text,racks.Visible="SurvivalFindRack",UDim2.new(1,-16,0,138),
		fr and "CASIERS" or "RACKS",false
	racks.Parent=parent
	local function locked(id)
		return localPlayer:GetAttribute(Plan.kitAttribute(id))~=true
	end
	racks.Activated:Connect(function()
		if not racks.Visible or workspace:GetAttribute("IYSurvivalStage")~="PREPARE" then return end
		local now=workspace:GetServerTimeNow()
		local id=RackGuide.read(parent:GetAttribute(RackGuide.ATTRIBUTE),now)
		parent:SetAttribute(RackGuide.ATTRIBUTE,RackGuide.encode(RackGuide.next(id,locked),now))
	end)
	local stay = Instance.new("TextButton")
	stay.Name="SurvivalStayVote"
	stay.AnchorPoint,stay.Position=Vector2.new(.5,0),UDim2.new(.5,0,0,126)
	stay.Size=UDim2.fromOffset(232,42)
	stay.BackgroundColor3,stay.TextColor3=Color3.fromRGB(36,55,59),Color3.fromRGB(237,247,233)
	stay.Font,stay.TextSize,stay.ZIndex=Enum.Font.GothamBold,13,13
	stay.Visible=false
	buttonCorner:Clone().Parent=stay
	stay.Parent=parent
	local tapAfter=0
	stay.Activated:Connect(function()
		local now=os.clock()
		if not stay.Visible or now<tapAfter then return end
		local remote=game:GetService("ReplicatedStorage"):FindFirstChild("SurvivalStayVote")
		local token=workspace:GetAttribute("TZStayToken")
		if not remote or type(token)~="number" then return end
		tapAfter=now+.34
		remote:FireServer(token,localPlayer:GetAttribute("TZStayVote")~=token)
	end)
	local colors = {
		WAVE = Color3.fromRGB(255,217,144),
		DEFEAT = Color3.fromRGB(255,159,153),
		PREPARE = Color3.fromRGB(185,234,212),
	}
	task.spawn(function()
		while label.Parent do
			local stage = workspace:GetAttribute("IYSurvivalStage")
			local wave = workspace:GetAttribute("IYSurvivalWave") or 0
			local remaining = workspace:GetAttribute("IYSurvivalRemaining") or 0
			local deadline = workspace:GetAttribute("IYSurvivalDeadline") or 0
			local now = workspace:GetServerTimeNow()
			local time = math.max(0,math.ceil(deadline-now))
			local surge = workspace:GetAttribute("IYSurvivalSurge") == true
			local patternKey=Plan.wavePattern(wave)
			local pattern=Plan.WAVE_PATTERNS[patternKey]
			local points = localPlayer:GetAttribute("IYSurvivalPoints") or 0
			local current=localPlayer.Character
			local health=current and current:FindFirstChildOfClass("Humanoid")
			local deploying=localPlayer:GetAttribute("IYSurvivalDeploying")==true
			local alive=health~=nil and health.Health>0 and not deploying
			local member=localPlayer:GetAttribute("IYSurvivalMember")==true
			local rank=WatchPlan.visibleRank(localPlayer:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE))
			local waitStatus=WatchPlan.status(stage,alive and member,member,deploying,
				workspace:GetAttribute("IYSurvivalTeamSize"),Plan.MAX_PLAYERS,rank,localPlayer:GetAttribute(WatchPlan.DEFERRED_ATTRIBUTE)==true)
			local waitLine=waitStatus and WAIT[waitStatus][fr and 1 or 2]
			if rank and (waitStatus=="FULL" or waitStatus=="QUEUED") then
				waitLine=(fr and "FILE · PLACE %d" or "QUEUE · POSITION %d"):format(rank)
			end
			loadout.Visible = alive and member and not current:GetAttribute("IYSurvivalDowned")
				and (stage == "WAVE" or stage == "PREPARE")
			local guideId=RackGuide.read(parent:GetAttribute(RackGuide.ATTRIBUTE),now)
			if not loadout.Visible or (guideId and not locked(guideId)) or not guideId then
				if parent:GetAttribute(RackGuide.ATTRIBUTE)~=nil then parent:SetAttribute(RackGuide.ATTRIBUTE,nil) end
				guideId=nil
			end
			local moduleSlot=Modules.offerSlot(wave,localPlayer:GetAttribute(Modules.OFFER_SLOT))
			local pickerOpen=moduleSlot~=nil and not localPlayer:GetAttribute(moduleSlot) and time>0
				and localPlayer:GetAttribute("IYSurvivalModuleOfferWave")==wave
				and localPlayer:GetAttribute("IYSurvivalModuleOffer")~=nil
			racks.Visible=loadout.Visible and stage=="PREPARE" and not pickerOpen and RackGuide.next(nil,locked)~=nil
			racks.Text=guideId and (RackGuide.next(guideId,locked) and (fr and "CASIER SUIV." or "NEXT RACK")
				or (fr and "MASQUER" or "HIDE")) or (fr and "CASIERS" or "RACKS")
			local armor = localPlayer:GetAttribute("IYSurvivalArmor") or 0
			local waveAward = localPlayer:GetAttribute("IYSurvivalLastWaveAward") or 0
			local power = workspace:GetAttribute("IYSurvivalPowerCount") or 0
			local gatePresent = workspace:GetAttribute("IYSurvivalGatePresent")==true
			local gateOpen = workspace:GetAttribute("IYSurvivalGateOpen")==true
			local record = localPlayer:GetAttribute("IYSurvivalBestCleared") or 0
			local recordState = localPlayer:GetAttribute("IYSurvivalRecordStatus")
			local suffix=recordState=="LOCAL" and " · SESSION"
				or recordState=="OFFLINE" and (fr and " · NON CONFIRMÉ" or " · UNCONFIRMED")
				or (recordState=="PENDING" or recordState=="SAVING") and (fr and " · EN ATTENTE" or " · PENDING") or ""
			local recordText = recordState=="LOADING" and (fr and "RECORD EN LECTURE" or "LOADING BEST")
				or (fr and "RECORD %d" or "BEST %d"):format(record)..suffix
			local kit = (fr and "%d PTS · PROT. %d · RÉSEAU %d/2" or "%d PTS · ARMOR %d · GRID %d/2"):format(points,armor,power)
			if power==2 and gatePresent and gateOpen then
				kit = (fr and "%d PTS · PROT. %d · NORD OUVERT" or "%d PTS · ARMOR %d · NORTH OPEN"):format(points,armor)
			end
			local purchased=StationOffer.read(localPlayer:GetAttribute(StationOffer.ATTRIBUTE),now)
			local rack=RackOffer.read(localPlayer:GetAttribute(RackOffer.ATTRIBUTE),now)
			local purchaseNotice
			if rack and (not purchased or rack.at>=purchased.at) then purchaseNotice=RackOffer.receipt(rack,fr)
			elseif purchased then purchaseNotice=StationOffer.receipt(purchased,fr) end
			local supplyNotice=nil
			if (localPlayer:GetAttribute("TZSupplyUntil") or 0)>now then
				local n=localPlayer:GetAttribute("TZSupplyAmount") or 0
				local kind=localPlayer:GetAttribute("TZSupplyKind")
				if kind=="AID" then supplyNotice=(fr and "TROUSSE PARTAGÉE · +%g PV" or "SHARED MEDKIT · +%g HP"):format(n)
				elseif kind=="ARMOR" then supplyNotice=(fr and "PLAQUE PARTAGÉE · +%g ARMURE" or "SHARED PLATE · +%g ARMOR"):format(n) end
			end
			local cue,urgentFirst
			if not firstRun.done then
				local c=localPlayer.Character
				local h=c and c:FindFirstChildOfClass("Humanoid")
				local playing=localPlayer:GetAttribute("IYSurvivalMember")==true and h and h.Health>0
					and c:GetAttribute("IYSurvivalDowned")~=true
				local ammo=readAmmo and readAmmo()
				urgentFirst=playing and time<=12 and stage=="WAVE"
				cue=FirstRun.step(firstRun,{
					stage=stage,wave=wave,now=now,playing=playing,best=record,records=recordState,
					scenario=workspace:GetAttribute("IYStudioScenarioActive")~=nil,
					cleared=localPlayer:GetAttribute("IYSurvivalLastClearedWave"),bonus=waveAward,
					freeModule=localPlayer:GetAttribute("IYSurvivalModuleOfferWave")==wave
						and localPlayer:GetAttribute("IYSurvivalModuleOffer")~=nil
						and not localPlayer:GetAttribute("IYSurvivalModule"),
					hit=playerGui:GetAttribute("TZOnboardingHit")==true,
					loaded=ammo and ammo.loaded,capacity=ammo and ammo.capacity,reloading=ammo and ammo.reloading,
					suppressed=urgentFirst or supplyNotice~=nil,
				})
			end
			local cueText=cue and FirstRun.text(cue,FirstRun.input(UserInputService:GetLastInputType().Name,
				UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled),fr,waveAward)
			if cue~=shownCue then shownCue=cue; parent:SetAttribute("TZFirstRunCue",cue) end
			label.TextColor3 = colors[stage] or colors.WAVE
			stay.Visible=false
			if stage == "DEPLOY" then
				label.Text = fr and "DÉPLOIEMENT DU GROUPE\nEn attente du premier survivant"
					or "DEPLOYING SQUAD\nWaiting for the first survivor"
				if waitStatus=="LOADING" or waitStatus=="FULL" or waitStatus=="QUEUED" then label.Text=waitLine end
			elseif stage == "PREPARE" then
				local mission=Mission.decode(workspace:GetAttribute(Mission.ATTRIBUTE))
				local goalText=Mission.prepare(mission,wave,fr)
				if surge then
					label.Text = (fr and "ASSAUT %d DANS %ds" or "SURGE %d IN %ds"):format(wave,time)
				elseif pattern then
					label.Text = ("%s %d · %ds"):format(fr and pattern.fr or pattern.en,wave,time)
				else
					label.Text = (fr and "VAGUE %d DANS %ds" or "WAVE %d IN %ds"):format(wave,time)
				end
				if waitLine then
					label.Text ..= "\n"..waitLine
				elseif purchaseNotice then
					label.Text ..= "\n"..purchaseNotice
				elseif cueText then
					label.Text ..= "\n"..cueText
				elseif supplyNotice then
					label.Text ..= "\n" .. supplyNotice
				elseif EvacView.continued(workspace:GetAttribute(EvacView.STAY_RECEIPT),wave,now) then
					label.Text ..= fr and "\nPOURSUITE CONFIRMÉE" or "\nCONTINUATION CONFIRMED"
				elseif goalText and (not pattern or time>=7 or wave==mission.goal) then
					label.Text ..= "\n" .. goalText .. (" · %d pts"):format(points)
				elseif pattern then
					label.Text ..= "\n" .. (fr and pattern.hintFr or pattern.hintEn)
				else
					label.Text ..= "\n" .. (waveAward > 0 and ("+" .. waveAward .. "  ·  ") or "") .. kit
				end
			elseif stage == "WAVE" then
				local clock,urgent = Plan.waveClock(deadline,now)
				local c = localPlayer.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				local untilRescue = localPlayer:GetAttribute("IYSurvivalDownUntil")
				if typeof(untilRescue) == "number" and h and h.Health > 0 then
					local left = math.max(0,math.ceil(untilRescue-now))
					label.TextColor3 = Color3.fromRGB(255,159,153)
					label.Text = (fr and "À TERRE  ·  SECOURS %ds" or "DOWNED  ·  RESCUE %ds"):format(left)
						.. ("\n%d %s · %s"):format(remaining,fr and "INFECTÉS" or "INFECTED",clock)
				elseif localPlayer:GetAttribute("IYSurvivalMember") ~= true or deploying or not h or h.Health <= 0 then
					label.Text = waitLine or WAIT.RETURN[fr and 1 or 2]
						.. ("\n%d %s · %s"):format(remaining,fr and "INFECTÉS" or "INFECTED",clock)
				else
					local defenseNotice=not urgent and not cueText
						and (DefensePlan.readNotice(localPlayer:GetAttribute(DefensePlan.NOTICE_ATTRIBUTE),now,fr)
							or DefensePlan.readNotice(localPlayer:GetAttribute(DefensePlan.SQUAD_NOTICE_ATTRIBUTE),now,fr))
					local title = surge and (fr and "ASSAUT" or "SURGE")
						or (pattern and (fr and pattern.fr or pattern.en)) or (fr and "VAGUE" or "WAVE")
					if urgent then label.TextColor3 = colors.DEFEAT
					elseif surge then label.TextColor3 = Color3.fromRGB(255,176,132) end
					local hintUntil = playerGui:GetAttribute("IYSurvivalKitHintUntil") or 0
					local hint = playerGui:GetAttribute("IYSurvivalKitHint")
					local line = os.clock() < hintUntil and type(hint) == "string" and hint or cueText or kit
					local deployShield=c:GetAttribute(Plan.DEPLOY_SHIELD_UNTIL) or 0
					local bossHealth=Plan.bossHud(workspace:GetAttribute(Plan.BOSS_HEALTH_ATTRIBUTE),wave,fr)
					local helping=CrewRescue.hud(now,nil,c:GetAttribute("TZRescueWorkingUntil"),Plan.RESCUE_HOLD,fr)
					local reviveUntil = localPlayer:GetAttribute("IYSurvivalReviveNoticeUntil") or 0
					local rescueUntil = localPlayer:GetAttribute("IYSurvivalRescueNoticeUntil") or 0
					local module = Modules.CARDS[localPlayer:GetAttribute("IYSurvivalModule")]
					local pair=Modules.loadout(localPlayer)
					local build=pair and Modules.BUILDS[pair]
					if os.clock()>=hintUntil and not cueText then
						if build then line ..= " · " .. (fr and build.fr or build.en)
						elseif module then line ..= " · " .. (fr and module.fr or module.en) end
					end
					if reviveUntil > now then
						line = fr and "RELEVÉ · PROTECTION TEMPORAIRE" or "REVIVED · TEMPORARY SHIELD"
					elseif rescueUntil > now then
						local award = localPlayer:GetAttribute("IYSurvivalRescueAward") or 0
						line = fr and "ALLIÉ RELEVÉ" or "TEAMMATE REVIVED"
						if award > 0 then line ..= (" · +%d PTS"):format(award) end
					elseif helping then
						line=helping
					elseif deployShield>now and not urgent and not cueText then
						line=(fr and "PROTECTION DE DÉPLOIEMENT · %ds" or "DEPLOYMENT SHIELD · %ds")
							:format(math.ceil(deployShield-now))
					elseif purchaseNotice and not urgent then
						line=purchaseNotice
					elseif supplyNotice then
						line=supplyNotice
					elseif defenseNotice then
						line=defenseNotice
					elseif (localPlayer:GetAttribute("TZBuildNoticeUntil") or 0)>now then
						local id=localPlayer:GetAttribute("TZBuildNotice")
						local amount=localPlayer:GetAttribute("TZBuildAmount") or 0
						if id=="CAPACITOR" then
							line=(fr and "BLINDAGE CAPACITIF · +%g ARMURE" or "CAPACITOR ARMOR · +%g ARMOR"):format(amount)
						elseif id=="CRYO" then
							line=(fr and "GIVRE RÉPARATEUR · +%g PV" or "RESTORATIVE FROST · +%g HP"):format(amount)
						end
					elseif (localPlayer:GetAttribute("IYSurvivalComboUntil") or 0)>now then
						line = fr and "SYNERGIE · SURTENSION FROIDE" or "SYNERGY · COLD SURGE"
					elseif (localPlayer:GetAttribute("IYSurvivalModuleFlashUntil") or 0)>now then
						line = fr and "BOBINE · ONDE PROPAGÉE" or "COIL · PULSE SPREAD"
					elseif bossHealth and not urgent and not cueText and os.clock()>=hintUntil then
						line=bossHealth
					elseif not urgent and not cueText and os.clock()>=hintUntil and patternKey=="SPLIT" then
						line=incoming(wave,now,c,fr) or line
					end
					local root=c:FindFirstChild("HumanoidRootPart")
					local p=root and root.Position
					local danger=p and Plan.localDanger(workspace:GetAttribute(Plan.BOSS_DANGER_ATTRIBUTE),now,p.X,p.Y,p.Z)
					if danger=="F" then
						line = fr and "FISSURE · SORS DE LA ZONE" or "FRACTURE · LEAVE THE ZONE"
					elseif danger=="B" then
						line = fr and "ONDE · SORS DU CERCLE OU ABRITE-TOI" or "SHOCKWAVE · LEAVE THE RING OR TAKE COVER"
					elseif not helping and reviveUntil<=now and rescueUntil<=now
						and (workspace:GetAttribute("IYPhaserArrivalUntil") or 0)>now then
						line = fr and "DÉPHASEUR · LE SOL VA SE FISSURER" or "PHASER · WATCH FOR FLOOR FRACTURES"
					elseif not helping and reviveUntil<=now and rescueUntil<=now
						and (workspace:GetAttribute("IYBreakerArrivalUntil") or 0)>now then
						line = fr and "BRISE-QUAI · ÉVITEZ LE CERCLE" or "DOCKBREAKER · AVOID THE CIRCLE"
					end
					label.Text = (fr and "%s %d · %d INFECTÉS · %s" or "%s %d · %d INFECTED · %s")
						:format(title,wave,remaining,clock) .. "\n" .. line
				end
			elseif stage == "EXTRACT" then
				label.TextColor3 = Color3.fromRGB(164,245,219)
				local ready = workspace:GetAttribute("IYSurvivalEvacReady") or 0
				local alive = workspace:GetAttribute("IYSurvivalEvacTotal") or 0
				local armed = workspace:GetAttribute("IYSurvivalEvacArmed") == true
				local hold = workspace:GetAttribute("IYSurvivalEvacHoldUntil")
				local evacState=EvacView.state(stage,armed,hold,nil,now,deadline,Plan.EVACUATION_HOLD)
				local character = localPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local hum = character and character:FindFirstChildOfClass("Humanoid")
				local zone = workspace:FindFirstChild("Survival extraction zone")
				local inside = false
				if root and zone and zone:IsA("BasePart") then
					local delta = root.Position-zone.Position
					inside = Plan.evacuationContains(delta.X,delta.Y,delta.Z)
				end
				local resident=hum~=nil and hum.Health>0 and localPlayer:GetAttribute("IYSurvivalMember")==true
					and not (character and character:GetAttribute("IYSurvivalDowned")==true)
				local token=workspace:GetAttribute("TZStayToken")
				local solo=alive==1
				local stayingUntil=workspace:GetAttribute("TZStayHoldUntil")
				local confirmed=type(token)=="number" and localPlayer:GetAttribute("TZStayVote")==token
				if resident and not armed and time>0 and alive>0 and type(token)=="number"
					and (confirmed or StayVote.canStart(now,deadline))
					and game:GetService("ReplicatedStorage"):FindFirstChild("SurvivalStayVote") then
					stay.Text=EvacView.stayLabel(solo,confirmed,workspace:GetAttribute("TZStayReady") or 0,alive,
						stayingUntil,now,wave+Plan.EVACUATION_INTERVAL,fr)
					stay.Visible=true
				end
				local instruction
				if not resident then
					instruction = waitLine or (fr and "EXTRACTION DES SURVIVANTS" or "SURVIVORS EXTRACTING")
				elseif evacState=="LATE" then
					instruction = fr and "TROP TARD POUR ARMER LA BALISE" or "TOO LATE TO ARM THE BEACON"
				elseif not armed then
					if inside then
						instruction = solo and (fr and "MAINTIENS LA BALISE, PUIS RESTE DANS LE CERCLE"
							or "HOLD THE BEACON, THEN STAY IN THE ZONE")
							or (fr and "ACTIVEZ LA BALISE, PUIS REGROUPEZ-VOUS" or "ARM THE BEACON, THEN GROUP UP")
					else
						instruction=fr and "POUR SORTIR : REJOIGNEZ LA BALISE" or "TO LEAVE: REACH THE BEACON"
					end
				elseif not inside then
					instruction = fr and "ENTREZ DANS LE CERCLE" or "STEP INTO THE ZONE"
				elseif ready < alive then
					instruction = fr and "RESTEZ ICI · ÉQUIPE EN ROUTE" or "STAY HERE · WAITING FOR TEAM"
					local name,count=missingName(workspace:GetAttribute("TZEvacRoster"),localPlayer.UserId)
					if name then
						instruction=(fr and "EN ATTENTE : " or "WAITING FOR: ")..name
							..(count>1 and (" +%d"):format(count-1) or "")
					end
				elseif type(hold) == "number" then
					instruction = hold>now and (fr and "DÉPART DANS %.1fs" or "DEPARTING IN %.1fs")
						:format(math.ceil((hold-now)*10)/10)
						or (fr and "CONFIRMATION EN COURS" or "AWAITING CONFIRMATION")
				else
					instruction = fr and "RESTEZ DANS LE CERCLE" or "HOLD IN THE ZONE"
				end
				local title=armed and "EXTRACTION" or (fr and "EXTRAIRE OU CONTINUER" or "EXTRACT OR CONTINUE")
				local mission=not armed and Mission.decode(workspace:GetAttribute(Mission.ATTRIBUTE))
				if evacState=="LATE" then
					title=fr and "BALISE INDISPONIBLE" or "BEACON UNAVAILABLE"
				elseif solo and mission and mission.goal>wave then
					title=(fr and "EXTRACTION V%d · OBJECTIF V%d" or "EXTRACT W%d · GOAL W%d"):format(wave,mission.goal)
				end
				local tally=(solo or evacState=="LATE") and "" or (" · %d/%d"):format(ready,alive)
				label.Text = title..tally..(" · %ds\n"):format(time)..instruction
			elseif stage == "EXTRACTED" then
				label.TextColor3 = Color3.fromRGB(164,245,219)
				local best=localPlayer:GetAttribute("IYSurvivalBestExtraction") or 0
				local extractionText=recordState=="LOADING" and (fr and "RECORD EN LECTURE" or "LOADING BEST")
					or (best>0 and (fr and "MEILLEURE EXTRACTION %d" or "BEST EXTRACTION %d"):format(best)..suffix
						or (fr and "AUCUNE EXTRACTION PERSONNELLE" or "NO PERSONAL EXTRACTION"))
				label.Text = (fr and "ÉQUIPE EXTRAITE  ·  VAGUE %d" or "SQUAD EXTRACTED  ·  WAVE %d"):format(wave)
					.. "\n" .. extractionText
			elseif stage == "DEFEAT" then
				local timeout = workspace:GetAttribute("IYSurvivalFailure") == "TIMEOUT"
				local cause = timeout and (fr and "TEMPS ÉCOULÉ · %d RESTANTS" or "TIME UP · %d LEFT"):format(remaining)
					or (fr and "ÉQUIPE TOMBÉE" or "SQUAD DOWN")
				label.Text = cause .. ("\n%s"):format(recordText)
			else
				label.Text = Plan.TITLE .. (fr and "  /  SURVIE" or "  /  SURVIVAL")
			end
			local scenario = workspace:GetAttribute("IYStudioScenarioActive")
			if scenario then label.Text = "[STUDIO · " .. scenario .. "]  " .. label.Text end
			task.wait(.25)
		end
	end)
end
