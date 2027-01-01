-- Compact survivor navigation. Only allied status and static objectives are shown.
local Players = game:GetService("Players")
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalPlan)

local FR = {EXTRACT="Extraction",RESCUE="Allié à relever",RELAY="Relais",AID="Soins",ARMOR="Armure"}
local EN = {EXTRACT="Extraction",RESCUE="Revive teammate",RELAY="Relay",AID="Aid",ARMOR="Armor"}
local SECTORS_FR = {"devant","av. droite","droite","arr. droite","derrière","arr. gauche","gauche","av. gauche"}
local SECTORS_EN = {"ahead","front right","right","back right","behind","back left","left","front left"}
local STATIONS = {EXTRACT="Survival extraction zone",AID="Survival aid station",ARMOR="Survival armor station"}

local function part(name)
	local item=workspace:FindFirstChild(name)
	return item and item:IsA("BasePart") and item or nil
end

local function nearestTeammate(player, origin, now)
	local nearest,best,expires = nil,math.huge,nil
	for _, other in ipairs(Players:GetPlayers()) do
		local untilTime = other:GetAttribute("IYSurvivalDownUntil")
		local ch = other.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if other ~= player and other:GetAttribute("IYSurvivalMember") == true
			and root and type(untilTime) == "number" and untilTime > now then
			local distance=(root.Position-origin).Magnitude
			if distance < best then nearest,best,expires=root,distance,untilTime end
		end
	end
	return nearest,expires
end

local function nearestRelay(origin, mask)
	local target,index,dist = nil,nil,math.huge
	for i=1,2 do
		local relay = not Plan.relayActive(mask,i) and part("Survival relay "..i)
		if relay then
			local distance = (relay.Position-origin).Magnitude
			if distance < dist then target,index,dist=relay,i,distance end
		end
	end
	return target,index
end

return function(parent,player)
	local fr = string.sub(string.lower(player.LocaleId),1,2) == "fr"
	local labels,sectors = fr and FR or EN,fr and SECTORS_FR or SECTORS_EN
	local card = Instance.new("Frame")
	card.Name = "SurvivalRouteGuide"
	card.Position,card.Size = UDim2.fromOffset(14,86),UDim2.new(1,-152,0,34)
	card.BackgroundColor3,card.BackgroundTransparency = Color3.fromRGB(21,29,30),.16
	card.Visible,card.ZIndex = false,12
	card.Parent = parent
	local clamp = Instance.new("UISizeConstraint")
	clamp.MaxSize = Vector2.new(270,34)
	clamp.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,6)
	corner.Parent = card
	local arrow = Instance.new("TextLabel")
	arrow.Position,arrow.Size = UDim2.fromOffset(4,4),UDim2.fromOffset(24,26)
	arrow.Text,arrow.TextSize,arrow.TextColor3 = "▲",17,Color3.fromRGB(255,209,127)
	arrow.BackgroundTransparency,arrow.Font,arrow.ZIndex = 1,Enum.Font.GothamBold,13
	arrow.Parent = card
	local caption = Instance.new("TextLabel")
	caption.Position,caption.Size = UDim2.fromOffset(33,0),UDim2.new(1,-36,1,0)
	caption.BackgroundTransparency,caption.TextColor3 = 1,Color3.fromRGB(248,242,219)
	caption.TextXAlignment,caption.Font,caption.ZIndex = Enum.TextXAlignment.Left,Enum.Font.GothamMedium,13
	caption.TextScaled,caption.TextWrapped = true,true
	caption.Parent = card
	local size = Instance.new("UITextSizeConstraint")
	size.MinTextSize,size.MaxTextSize = 9,14
	size.Parent = caption
	task.spawn(function()
		while card.Parent do
			local stage = workspace:GetAttribute("IYSurvivalStage")
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			local camera = workspace.CurrentCamera
			local active = stage == "EXTRACT" or stage == "PREPARE" or stage == "WAVE"
			local target,goal,index,rescueExpires
			local now = workspace:GetServerTimeNow()
			if active and root and hum and hum.Health > 0 and not character:GetAttribute("IYSurvivalDowned") and camera then
				local mask = workspace:GetAttribute("IYSurvivalRelayMask") or 0
				local points = player:GetAttribute("IYSurvivalPoints") or 0
				local armor = player:GetAttribute("IYSurvivalArmor") or 0
				local rescue,relay
				if stage == "WAVE" then
					rescue,rescueExpires = nearestTeammate(player,root.Position,now)
				end
				if stage ~= "EXTRACT" and not rescue then
					relay,index = nearestRelay(root.Position,mask)
				end
				goal = Plan.routeGoal(stage,rescue ~= nil,relay ~= nil,
					hum.Health <= hum.MaxHealth*.50 and points >= Plan.supplyPrice("AID",mask),
					armor <= 10 and points >= Plan.supplyPrice("ARMOR",mask))
				target = goal == "RESCUE" and rescue or goal == "RELAY" and relay
					or (goal and STATIONS[goal] and part(STATIONS[goal]))
			end
			card.Visible = target ~= nil
			if target and goal then
				local delta = target.Position - root.Position
				local cameraRight = camera.CFrame.RightVector
				local right = cameraRight.X*delta.X+cameraRight.Z*delta.Z
				local forward = cameraRight.Z*delta.X-cameraRight.X*delta.Z
				local sector,degrees = Plan.routeSector(right,forward)
				local studs = math.floor(delta.Magnitude+.5)
				arrow.Rotation = degrees
				local name = labels[goal]
				if goal == "RELAY" then name ..= index == 1 and " A" or " B" end
				local direction = studs < 4 and (fr and "ici" or "here") or sectors[sector]
				if goal == "RESCUE" then
					caption.Text = (fr and "Allié à relever · %ds\n%s · %d st" or "Revive teammate · %ds\n%s · %d st")
						:format(math.max(0,math.ceil(rescueExpires-now)),direction,studs)
				else
					caption.Text = ("%s · %s · %d st"):format(name,direction,studs)
				end
			end
			task.wait(.18)
		end
	end)
end
