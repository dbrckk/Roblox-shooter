local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Summary = require(Shared.SurvivalRunSummary)
local Modules = require(Shared.SurvivalModules)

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
	frame.Position,frame.AnchorPoint = UDim2.new(.5,0,0,96),Vector2.new(.5,0)
	frame.Size = UDim2.new(.88,0,0,188)
	frame.BackgroundColor3,frame.BackgroundTransparency = Color3.fromRGB(20,29,34),.07
	frame.ZIndex,frame.Visible = 16,false
	local clamp = Instance.new("UISizeConstraint")
	clamp.MaxSize = Vector2.new(386,188)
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
	local title = label(7,24,mint,16,true)
	local modules = label(33,22,paper,14,false)
	local numbers = label(57,30,paper,14,true)
	local action = label(89,32,mint,15,false)
	local replay = Instance.new("TextButton")
	replay.Name = "ReplayReady"
	replay.Position,replay.Size = UDim2.fromOffset(10,130),UDim2.new(1,-20,0,46)
	replay.BackgroundColor3,replay.TextColor3 = Color3.fromRGB(39,81,75),paper
	replay.Font,replay.TextSize,replay.ZIndex = Enum.Font.GothamBold,15,17
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0,6)
	buttonCorner.Parent = replay
	replay.Parent = frame
	replay.Activated:Connect(function()
		local token = workspace:GetAttribute("IYSurvivalReplayToken")
		local remote = ReplicatedStorage:FindFirstChild("SurvivalReplayReady")
		if frame.Visible and replay.Active and type(token)=="number"
			and remote and remote:IsA("RemoteEvent") then remote:FireServer(token) end
	end)
	frame.Parent = parent

	local function update()
		local stage = workspace:GetAttribute("IYSurvivalStage")
		local data = Summary.decode(player:GetAttribute(Summary.ATTRIBUTE))
		frame.Visible = data~=nil and (stage=="DEFEAT" or stage=="EXTRACTED")
		if not frame.Visible then return end
		title.Text = stage=="EXTRACTED" and (data.extracted and (fr and "TU AS ÉTÉ EXTRAIT" or "YOU EXTRACTED")
			or (fr and "ÉQUIPE EXTRAITE SANS TOI" or "TEAM EXTRACTED WITHOUT YOU"))
			or (fr and "TA MANCHE" or "YOUR RUN")
		local loadout = {}
		for _, attribute in ipairs({"IYSurvivalModule","IYSurvivalModuleSecondary"}) do
			local module = Modules.CARDS[player:GetAttribute(attribute)]
			if module then table.insert(loadout,fr and module.fr or module.en) end
		end
		local pair=Modules.loadout(player)
		local build=pair and Modules.BUILDS[pair]
		modules.Text = build and (fr and build.fr or build.en)
			or (#loadout>0 and table.concat(loadout," + ") or (fr and "Aucun module" or "No modules"))
		numbers.Text = (fr and "%d élim. · %d secours · %d relais" or "%d kills · %d revives · %d relays")
			:format(data.kills,data.revives,data.relays)
		local key,amount = Summary.feature(data)
		action.Text = key and FEATURES[key][fr and 1 or 2]:format(amount) or ""
		local token = workspace:GetAttribute("IYSurvivalReplayToken")
		local ready = workspace:GetAttribute("IYSurvivalReplayReady") or 0
		local total = workspace:GetAttribute("IYSurvivalReplayTotal") or 0
		local canVote = token~=nil and total>0 and player:GetAttribute("IYSurvivalMember")==true
		local voted = canVote and player:GetAttribute("IYSurvivalReplayVote")==token
		replay.Visible,replay.Active,replay.Selectable = canVote,canVote and not voted,canVote and not voted
		replay.AutoButtonColor = replay.Active
		if voted then
			replay.Text = (fr and "PRÊT · %d/%d" or "READY · %d/%d"):format(ready,total)
		else
			replay.Text = (fr and "REJOUER · %d/%d" or "PLAY AGAIN · %d/%d"):format(ready,total)
		end
	end
	for _, attr in ipairs({"IYSurvivalStage","IYSurvivalReplayToken","IYSurvivalReplayReady","IYSurvivalReplayTotal"}) do
		workspace:GetAttributeChangedSignal(attr):Connect(update)
	end
	player:GetAttributeChangedSignal(Summary.ATTRIBUTE):Connect(update)
	player:GetAttributeChangedSignal("IYSurvivalReplayVote"):Connect(update)
	update()
end
