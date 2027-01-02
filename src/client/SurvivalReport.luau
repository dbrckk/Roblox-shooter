local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Summary = require(Shared.SurvivalRunSummary)
local Modules = require(Shared.SurvivalModules)
local Debrief = require(Shared.SurvivalDebriefPlan)
local ReplayView = require(Shared.SurvivalReplayView)
local RecordView = require(Shared.SurvivalRecordView)
local Mission = require(Shared.SurvivalMission)

local TIPS={
	BUILD={"À la prochaine manche, associe deux modules pour une synergie.",
		"Next run, pair two modules for a synergy."},
	REGROUP={"À la balise, restez tous dans le cercle jusqu’au départ.",
		"At the beacon, keep everyone in the zone until departure."},
	BREAKER={"Brise-quai : quand il écarte les bras, sors de l’anneau.",
		"Dockbreaker: when its arms spread, leave the ring."},
	PHASER={"Déphaseur : quitte la croix au sol avant la fissure.",
		"Phaser: leave the marked cross before it ruptures."},
	CLOCK={"Garde un œil sur le chrono : la vague doit être terminée à temps.",
		"Watch the clock: the wave must be cleared in time."},
	ARM={"À la prochaine fenêtre, activez la balise avant le regroupement.",
		"Next extraction window, arm the beacon before grouping up."},
	RESCUE={"Restez assez proches pour pouvoir relever un équipier.",
		"Stay close enough to revive a teammate."},
	GRID={"Rétablis les deux relais pour payer moins cher soins et armure.",
		"Restore both relays to lower aid and armor prices."},
	SUPPLY={"Entre deux vagues, vérifie tes PV et repère les postes de soins.",
		"Between waves, check your health and locate the aid stations."},
}


local FEATURES = {
	combos={"%d synergie(s) déclenchée(s)","%d synergies triggered"},
	revives={"%d secours réussi(s)","%d revives completed"},
	relays={"%d relais rétabli(s)","%d relays restored"},
	armor={"+%d armure fournie par Secouriste","+%d armor from Medic"},
	pulse={"%d cibles touchées par les ondes","%d targets weakened by pulses"},
	frost={"%d ralentissements appliqués","%d slows applied"},
}

return function(parent,player)
	local fr = string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local frame = Instance.new("Frame")
	frame.Name = "SurvivalReport"
	frame.Position,frame.AnchorPoint = UDim2.new(.5,0,0,77),Vector2.new(.5,0)
	frame.Size = UDim2.new(.88,0,0,240)
	frame.BackgroundColor3,frame.BackgroundTransparency = Color3.fromRGB(20,29,34),.07
	frame.ZIndex,frame.Visible = 16,false
	local clamp = Instance.new("UISizeConstraint")
	clamp.MaxSize = Vector2.new(386,240)
	clamp.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,8)
	corner.Parent = frame

	local function label(y,h,color,fontSize,bold)
		local line = Instance.new("TextLabel")
		line.Position,line.Size = UDim2.fromOffset(10,y),UDim2.new(1,-20,0,h)
		line.TextColor3,line.BackgroundTransparency = color,1
		line.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
		line.TextSize,line.TextWrapped,line.TextScaled,line.ZIndex = fontSize,true,true,17
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize,limit.MaxTextSize = 10,fontSize
		limit.Parent = line
		line.Parent = frame
		return line
	end
	local paper = Color3.fromRGB(247,237,211)
	local mint = Color3.fromRGB(155,235,209)
	local title = label(7,21,mint,16,true)
	local context = label(28,32,paper,14,true)
	local teamLine = label(61,20,mint,13,true)
	local teamExtra = label(81,18,mint,12,false)
	local numbers = label(101,18,paper,13,true)
	local modules = label(120,18,paper,12,false)
	local recordLine = label(138,15,Color3.fromRGB(255,215,146),12,true)
	local action = label(155,30,mint,13,false)
	local defenseLine=label(119,17,mint,12,true)
	local replay = Instance.new("TextButton")
	replay.Name = "ReplayReady"
	replay.Position,replay.Size = UDim2.fromOffset(10,188),UDim2.new(1,-20,0,46)
	replay.BackgroundColor3,replay.TextColor3 = Color3.fromRGB(39,81,75),paper
	replay.Font,replay.TextSize,replay.ZIndex = Enum.Font.GothamBold,15,17
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0,6)
	buttonCorner.Parent = replay
	replay.Parent = frame
	replay.TextWrapped=true
	local pendingUntil=0
	local function replayState()
		return ReplayView.decode(workspace:GetAttribute(ReplayView.ATTRIBUTE))
	end
	replay.Activated:Connect(function()
		local data=replayState()
		local remote = ReplicatedStorage:FindFirstChild("SurvivalReplayReady")
		local now=workspace:GetServerTimeNow()
		if frame.Visible and replay.Active and data and now<data.nextAt and now>=pendingUntil
			and remote and remote:IsA("RemoteEvent") then
			pendingUntil=now+.34
			remote:FireServer(data.token,player:GetAttribute(ReplayView.VOTE_ATTRIBUTE)~=data.token)
		end
	end)
	frame.Parent = parent

	local function updateReplay()
		local data=replayState()
		local now=workspace:GetServerTimeNow()
		local canVote=data~=nil and data.total>0 and player:GetAttribute("IYSurvivalMember")==true
		local active=canVote and now<data.nextAt
		replay.Visible,replay.Active,replay.Selectable=canVote,active,active
		replay.AutoButtonColor=active
		if not canVote then return end
		local voted=player:GetAttribute(ReplayView.VOTE_ATTRIBUTE)==data.token
		local title=voted and (fr and "PRÊT · ANNULER" or "READY · CANCEL")
			or (fr and "PRÊT À REJOUER" or "READY TO PLAY")
		local detail=(fr and "%d/%d prêts · Départ dans %ds" or "%d/%d ready · Starts in %ds")
			:format(data.ready,data.total,math.max(0,math.ceil(data.nextAt-now)))
		local newText=active and (title.."\n"..detail) or (fr and "DÉPART…" or "STARTING…")
		if replay.Text~=newText then replay.Text=newText end
	end

	local ticking=false
	local function tickWhileVisible()
		if ticking or not replay.Visible then return end
		ticking=true
		task.spawn(function()
			while frame.Parent and frame.Visible and replay.Visible do
				updateReplay()
				task.wait(.20)
			end
			ticking=false
		end)
	end

	local function update()
		local stage = workspace:GetAttribute("IYSurvivalStage")
		local data = Summary.decode(player:GetAttribute(Summary.ATTRIBUTE))
		frame.Visible = data~=nil and (stage=="DEFEAT" or stage=="EXTRACTED")
		if not frame.Visible then return end
		local defenseText=Summary.defenseLine(data,fr)
		local compact=defenseText~=nil
		defenseLine.Visible=compact
		defenseLine.Text=defenseText or ""
		modules.Position,modules.Size=UDim2.fromOffset(10,compact and 136 or 120),
			UDim2.new(1,-20,0,compact and 14 or 18)
		recordLine.Position,recordLine.Size=UDim2.fromOffset(10,compact and 150 or 138),UDim2.new(1,-20,0,compact and 13 or 15)
		action.Position,action.Size=UDim2.fromOffset(10,compact and 163 or 155),
			UDim2.new(1,-20,0,compact and 24 or 30)
		local wave=workspace:GetAttribute("IYSurvivalWave")
		local result=Debrief.decode(workspace:GetAttribute(Debrief.ATTRIBUTE))
		if result and (result.wave~=wave or (stage=="EXTRACTED")~=(result.outcome=="EXTRACTED")) then result=nil end
		title.Text = stage=="EXTRACTED" and (data.extracted and (fr and "TU AS ÉTÉ EXTRAIT" or "YOU EXTRACTED")
			or (fr and "ÉQUIPE EXTRAITE SANS TOI" or "TEAM EXTRACTED WITHOUT YOU"))
			or (fr and "BILAN · VAGUE %d" or "DEBRIEF · WAVE %d"):format(wave or 0)
		if not result then context.Text=""
		elseif result.outcome=="EXTRACTED" then
			context.Text=(fr and "Départ confirmé · %d dans le cercle" or "Departure confirmed · %d in the zone"):format(result.crew)
		elseif result.outcome=="TIMEOUT" then
			context.Text=(fr and "Temps écoulé · %d infectés restants" or "Time up · %d infected left"):format(result.left)
		else
			context.Text=(fr and "Plus de survivant actif · %d infectés restants" or "No active survivors · %d infected left"):format(result.left)
		end
		local window=result and Debrief.lastWindow(result,fr)
		if window then context.Text..="\n"..window end
		if result then teamLine.Text,teamExtra.Text=Debrief.teamLines(result,fr)
		else teamLine.Text,teamExtra.Text="","" end
		local record=RecordView.decode(player:GetAttribute(RecordView.ATTRIBUTE))
		local loadout = {}
		for _, attribute in ipairs({"IYSurvivalModule","IYSurvivalModuleSecondary"}) do
			local module = Modules.CARDS[player:GetAttribute(attribute)]
			if module then table.insert(loadout,fr and module.fr or module.en) end
		end
		local pair=Modules.loadout(player)
		local build=pair and Modules.BUILDS[pair]
		modules.Text = build and (fr and build.fr or build.en)
			or (#loadout>0 and table.concat(loadout," + ") or (fr and "Aucun module" or "No modules"))
		numbers.Text = (fr and "Toi · %d élim. · %d secours · %d relais" or "You · %d kills · %d revives · %d relays")
			:format(data.kills,data.revives,data.relays)
		local key,amount = Summary.feature(data)
		local tip=result and Debrief.tip(result,data)
		action.Text = tip and TIPS[tip][fr and 1 or 2] or (key and FEATURES[key][fr and 1 or 2]:format(amount) or "")
		local mission=Mission.result(Mission.decode(workspace:GetAttribute(Mission.ATTRIBUTE)),fr)
		recordLine.Text=record and RecordView.caption(record,fr) or mission or ""
		if record and mission then action.Text=mission.."\n"..action.Text end
		if tip and key then
			local highlight=FEATURES[key][fr and 1 or 2]:format(amount)
			if #highlight<38 then modules.Text..=" · "..highlight end
		end
		updateReplay()
		tickWhileVisible()
	end
	for _, attr in ipairs({"IYSurvivalStage","IYSurvivalWave",Debrief.ATTRIBUTE,ReplayView.ATTRIBUTE,Mission.ATTRIBUTE}) do
		workspace:GetAttributeChangedSignal(attr):Connect(update)
	end
	player:GetAttributeChangedSignal(Summary.ATTRIBUTE):Connect(update)
	player:GetAttributeChangedSignal(ReplayView.VOTE_ATTRIBUTE):Connect(update)
	player:GetAttributeChangedSignal(RecordView.ATTRIBUTE):Connect(update)

	update()
end
