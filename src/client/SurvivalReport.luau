local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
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
	frame.Size = UDim2.new(.88,0,0,138)
	frame.BackgroundColor3,frame.BackgroundTransparency = Color3.fromRGB(20,29,34),.07
	frame.ZIndex,frame.Visible = 16,false
	local clamp = Instance.new("UISizeConstraint")
	clamp.MaxSize = Vector2.new(386,138)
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
	local action = label(89,40,mint,15,false)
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
		modules.Text = #loadout>0 and table.concat(loadout," + ") or (fr and "Aucun module" or "No modules")
		numbers.Text = (fr and "%d élim. · %d secours · %d relais" or "%d kills · %d revives · %d relays")
			:format(data.kills,data.revives,data.relays)
		local key,amount = Summary.feature(data)
		action.Text = key and FEATURES[key][fr and 1 or 2]:format(amount) or ""
	end
	workspace:GetAttributeChangedSignal("IYSurvivalStage"):Connect(update)
	player:GetAttributeChangedSignal(Summary.ATTRIBUTE):Connect(update)
	update()
end
