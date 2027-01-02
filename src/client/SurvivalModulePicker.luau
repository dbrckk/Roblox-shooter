local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = require(ReplicatedStorage:WaitForChild("Shared").SurvivalModules)
local Thumbnail = require(script.Parent.SurvivalModuleThumbnail)

return function(parent,player)
	local remote = ReplicatedStorage:WaitForChild("SurvivalModuleChoice",10)
	if not remote then return end
	local fr = string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local frame = Instance.new("Frame")
	frame.Name = "SurvivalModulePicker"
	frame.AnchorPoint,frame.Position = Vector2.new(.5,0),UDim2.new(.5,0,0,132)
	frame.Size = UDim2.new(.91,0,0,234)
	frame.BackgroundColor3,frame.BackgroundTransparency = Color3.fromRGB(17,26,30),.04
	frame.Visible,frame.ZIndex = false,20
	local clamp = Instance.new("UISizeConstraint")
	clamp.MaxSize = Vector2.new(365,234)
	clamp.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,8)
	corner.Parent = frame

	local title = Instance.new("TextLabel")
	title.Position,title.Size = UDim2.fromOffset(10,4),UDim2.new(1,-20,0,24)
	title.BackgroundTransparency,title.TextColor3 = 1,Color3.fromRGB(252,237,204)
	title.Font,title.TextSize,title.ZIndex = Enum.Font.GothamBold,16,21
	title.Parent = frame

	local function request(id)
		if id~="PASS" and Modules.has(player,id) then return end
		local serial = player:GetAttribute("IYSurvivalModuleOffer")
		if frame.Visible and type(serial)=="number" then remote:FireServer(serial,id) end
	end
	local cards = {}
	for index,id in ipairs(Modules.ORDER) do
		local data = Modules.CARDS[id]
		local button = Instance.new("TextButton")
		button.Position,button.Size = UDim2.fromOffset(8,31+(index-1)*52),UDim2.new(1,-16,0,48)
		button.BackgroundColor3 = Color3.fromRGB(33,45,51)
		button.Text,button.Selectable,button.ZIndex = "",true,21
		local paddingCorner = Instance.new("UICorner")
		paddingCorner.CornerRadius = UDim.new(0,5)
		paddingCorner.Parent = button
		local heading = Instance.new("TextLabel")
		heading.Position,heading.Size = UDim2.fromOffset(8,3),UDim2.new(1,-16,0,18)
		heading.Text = fr and data.fr or data.en
		heading.TextColor3 = Color3.fromRGB(table.unpack(data.accent))
		heading.BackgroundTransparency,heading.TextXAlignment = 1,Enum.TextXAlignment.Left
		heading.Font,heading.TextSize,heading.ZIndex = Enum.Font.GothamBold,14,22
		heading.Parent = button
		local detail = Instance.new("TextLabel")
		detail.Position,detail.Size = UDim2.fromOffset(8,21),UDim2.new(1,-16,0,24)
		detail.Text = fr and data.detailFr or data.detailEn
		detail.BackgroundTransparency,detail.TextXAlignment = 1,Enum.TextXAlignment.Left
		detail.TextColor3,detail.Font = Color3.fromRGB(238,239,237),Enum.Font.Gotham
		detail.TextWrapped,detail.TextScaled,detail.ZIndex = true,true,22
		local fontSize = Instance.new("UITextSizeConstraint")
		fontSize.MinTextSize,fontSize.MaxTextSize = 10,13
		fontSize.Parent = detail
		detail.Parent = button
		button.Activated:Connect(function() request(id) end)
		button.Parent = frame
		cards[id] = {button=button,heading=heading,detail=detail,data=data}
	end

	local skip = Instance.new("TextButton")
	skip.Position,skip.Size = UDim2.fromOffset(8,187),UDim2.new(1,-16,0,40)
	skip.Text = fr and "Continuer sans module" or "Continue without a module"
	skip.TextColor3,skip.BackgroundColor3 = Color3.fromRGB(239,231,211),Color3.fromRGB(39,44,47)
	skip.Font,skip.TextSize,skip.ZIndex = Enum.Font.GothamMedium,13,21
	skip.Activated:Connect(function() request("PASS") end)
	skip.Parent = frame
	frame.Parent = parent

	task.spawn(function()
		while frame.Parent do
			local seconds = math.max(0,math.ceil((workspace:GetAttribute("IYSurvivalDeadline") or 0)
				-workspace:GetServerTimeNow()))
			local character = player.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			local wave = workspace:GetAttribute("IYSurvivalWave")
			local slot = Modules.offerSlot(wave,player:GetAttribute(Modules.OFFER_SLOT))
			frame.Visible = slot~=nil and workspace:GetAttribute("IYSurvivalStage")=="PREPARE"
				and player:GetAttribute("IYSurvivalModuleOfferWave")==wave and seconds>0
				and player:GetAttribute("IYSurvivalModuleOffer")~=nil
				and player:GetAttribute("IYSurvivalMember")==true and player:GetAttribute("IYSurvivalDeploying")~=true
				and not player:GetAttribute(slot) and hum~=nil and hum.Health>0
				and character:GetAttribute("IYSurvivalDowned")~=true
			if frame.Visible then
				local n = slot==Modules.slot(4) and 2 or 1
				title.Text = ("MODULE %d/2 · %ds"):format(n,seconds)
				for id,card in pairs(cards) do
					local owned = Modules.has(player,id)
					card.button.Active,card.button.Selectable = not owned,not owned
					card.button.AutoButtonColor = not owned
					local wide = card.button.AbsoluteSize.X>=290
					if wide and not card.art and not card.artCheckedThisOffer then
						card.art = Thumbnail.mount(id,card.button)
						card.artCheckedThisOffer = true
					end
					local hasArt = wide and card.art~=nil
					if card.art then card.art.Visible=hasArt end
					if card.hadArt~=hasArt then
						card.hadArt=hasArt
						card.heading.Size=UDim2.new(1,hasArt and -60 or -16,0,18)
						card.detail.Size=UDim2.new(1,hasArt and -60 or -16,0,24)
					end
					local chosen = fr and "Déjà équipé" or "Already equipped"
					local idPair=n==2 and Modules.pair(player:GetAttribute("IYSurvivalModule"),id)
					local build=idPair and Modules.BUILDS[idPair]
					local pairText=build and (fr and build.previewFr or build.previewEn)
					card.detail.Text = owned and chosen or pairText or (fr and card.data.detailFr or card.data.detailEn)
				end
			else
				for _,card in pairs(cards) do card.artCheckedThisOffer=false end
			end
			task.wait(.15)
		end
	end)
end
