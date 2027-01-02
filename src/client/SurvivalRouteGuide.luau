-- At most one actionable hint; no damage, collection or revive from this HUD.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.SurvivalPlan)
local Supply = require(Shared.SurvivalFieldSupply)
local HelpView = require(Shared.SurvivalCrewRescueView)
local EvacView = require(Shared.SurvivalEvacView)
local GridView = require(Shared.SurvivalGridView)
local GateLayout = require(Shared.SurvivalGatePlan)

local RackGuide = require(Shared.SurvivalRackGuide)
local RackOffer = require(Shared.SurvivalRackOffer)

local FR = {EXTRACT="Extraction",RESCUE="Allié à relever",RELAY="Relais",AID="Soins",ARMOR="Armure",
	FIELD_AID="Trousse gratuite",FIELD_ARMOR="Plaque gratuite"}
local EN = {EXTRACT="Extraction",RESCUE="Revive teammate",RELAY="Relay",AID="Aid",ARMOR="Armor",
	FIELD_AID="Free medkit",FIELD_ARMOR="Free plate"}
local SECTORS_FR = {"devant","av. droite","droite","arr. droite","derrière","arr. gauche","gauche","av. gauche"}
local SECTORS_EN = {"ahead","front right","right","back right","behind","back left","left","front left"}
local STATIONS = {EXTRACT="Survival extraction zone",AID="Survival aid station",ARMOR="Survival armor station"}

local function part(name)
	local item=workspace:FindFirstChild(name)
	return item and item:IsA("BasePart") and item or nil
end

local function sightParams(arena)
	if not arena then return nil end
	local ray=RaycastParams.new()
	ray.FilterType,ray.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	ray.RespectCanCollide,ray.IgnoreWater=true,true
	return ray
end

local function blocked(origin,delta,ray)
	return ray~=nil and delta.Magnitude>.01 and workspace:Raycast(origin,delta,ray)~=nil
end

local function nearestTeammate(player,origin,human,now,ray)
	local best,score=nil,math.huge
	for _,other in ipairs(Players:GetPlayers()) do
		local deadline=other:GetAttribute("IYSurvivalDownUntil")
		local ch=other.Character
		local root=ch and ch:FindFirstChild("HumanoidRootPart")
		if other~=player and other:GetAttribute("IYSurvivalMember")==true and root and root:IsA("BasePart")
			and ch:GetAttribute("IYSurvivalDowned")==true and type(deadline)=="number" and deadline>now
			and not (HelpView.active(now,ch:GetAttribute("TZRescueHelpUntil"))
				and ch:GetAttribute("TZRescueHelper")~=player.UserId) then
			local delta=root.Position-origin
			local distance,remaining=delta.Magnitude,deadline-now
			if Plan.rescueGuideScore(distance,remaining,human.WalkSpeed,false) then
				local occluded=blocked(origin,delta,ray)
				local rank=Plan.rescueGuideScore(distance,remaining,human.WalkSpeed,occluded)
				if rank and rank<score then
					best,score={target=root,expires=deadline,name=other.DisplayName,blocked=occluded},rank
				end
			end
		end
	end
	return best
end

local function nearestSupplies(root,human,armor,now,ray)
	local folder=workspace:FindFirstChild(Supply.FOLDER)
	if not folder or not ray then return nil,nil end
	local best={}
	for _,item in ipairs(folder:GetChildren()) do
		local target=item:IsA("Model") and item.PrimaryPart
		local kind=item:GetAttribute("TZFieldKind")
		local expires=item:GetAttribute("TZFieldExpiresAt")
		if target and (kind=="AID" or kind=="ARMOR") then
			local delta=target.Position-root.Position
			local current=best[kind]
			if (not current or delta.Magnitude<current.distance)
				and Supply.guideCandidate(kind,delta.Magnitude,delta.Y,expires,now,human.WalkSpeed,
					human.Health,human.MaxHealth,armor,Plan.ARMOR_CAPACITY)
				and not blocked(root.Position,delta,ray) then
				best[kind]={target=target,expires=expires,distance=delta.Magnitude}
			end
		end
	end
	return best.AID,best.ARMOR
end

local function shortName(name)
	local limit=utf8.offset(name,13)
	return limit and (string.sub(name,1,limit-1).."…") or name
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
			local target,goal,index,rescue,field,notice,energized,gatePoint,rack,rackBlocked
			local now = workspace:GetServerTimeNow()
			local deadline=workspace:GetAttribute("IYSurvivalDeadline") or 0
			if stage=="EXTRACT" then
				local state=EvacView.state(stage,workspace:GetAttribute("IYSurvivalEvacArmed")==true,
					workspace:GetAttribute("IYSurvivalEvacHoldUntil"),nil,now,deadline,Plan.EVACUATION_HOLD)
				active=now<deadline and EvacView.guide(state)
			end
			if active and root and hum and hum.Health>0 and player:GetAttribute("IYSurvivalMember")==true
				and not character:GetAttribute("IYSurvivalDowned") and camera then
				local mask=workspace:GetAttribute("IYSurvivalRelayMask") or 0
				local points=player:GetAttribute("IYSurvivalPoints") or 0
				local armor=player:GetAttribute("IYSurvivalArmor") or 0
				local relay,fieldAid,fieldArmor
				if stage~="EXTRACT" then
					local ray=sightParams(workspace:FindFirstChild("NeonStrikeArena"))
					if stage=="WAVE" then rescue=nearestTeammate(player,root.Position,hum,now,ray) end
					if not rescue then
						relay,index=nearestRelay(root.Position,mask)
						fieldAid,fieldArmor=nearestSupplies(root,hum,armor,now,ray)
					end
				end
				goal=Plan.routeGoal(stage,rescue~=nil,relay~=nil,
					hum.Health<=hum.MaxHealth*.50 and points>=Plan.supplyPrice("AID",mask),
					armor<=10 and points>=Plan.supplyPrice("ARMOR",mask),fieldAid~=nil,fieldArmor~=nil)
				field=goal=="FIELD_AID" and fieldAid or goal=="FIELD_ARMOR" and fieldArmor
				target=goal=="RESCUE" and rescue.target or goal=="RELAY" and relay
					or (field and field.target) or (goal and STATIONS[goal] and part(STATIONS[goal]))
				energized=GridView.decode(workspace:GetAttribute("TZGridPulse"),mask,now)
				if energized then
					local open=GridView.powered(mask,workspace:GetAttribute("IYSurvivalGatePresent"),
						workspace:GetAttribute("IYSurvivalGateOpen"))
					local routeable=false
					if not goal and open then
						local gate=Vector3.new(GateLayout.X,root.Position.Y,GateLayout.Z)
						local delta=gate-root.Position
						local ray=sightParams(workspace:FindFirstChild("NeonStrikeArena"))
						-- Never draw a straight arrow through a wall or from the catwalk.
						if ray and root.Position.Y>=0 and root.Position.Y<=5 and delta.Magnitude>4
							and delta.Magnitude<36 and not blocked(root.Position,delta,ray) then
							gatePoint=gate
							routeable=true
						end
					end
					notice=GridView.notice(goal,energized,mask,open,routeable)
				end
				local firstCue=parent:GetAttribute("TZFirstRunCue")
				if goal=="RELAY" and not notice and (firstCue=="MOVE" or firstCue=="FIRE") then
					target=nil
				end
				local selected=RackGuide.read(parent:GetAttribute(RackGuide.ATTRIBUTE),now)
				local _,nearEnd=Plan.waveClock(deadline,now)
				local warning=stage=="WAVE" and (nearEnd
					or (workspace:GetAttribute("IYPhaseWarningUntil") or 0)>now
					or (workspace:GetAttribute("IYPhaserArrivalUntil") or 0)>now
					or (workspace:GetAttribute("IYBreakerArrivalUntil") or 0)>now)
				if selected and RackGuide.priority(stage,goal,firstCue,notice,warning) then
					local candidate=part("Survival equipment "..selected)
					local ray=candidate and sightParams(workspace:FindFirstChild("NeonStrikeArena"))
					if ray and candidate:GetAttribute("TZRackOfferId")==selected and player:GetAttribute(Plan.kitAttribute(selected))~=true then
						rack=RackOffer.get(selected,false,points)
						if rack then
							local eye=root.Position+Vector3.new(0,1.3,0)
							rackBlocked=blocked(eye,candidate.Position+Vector3.new(0,1.3,0)-eye,ray)
							target,goal=candidate,"RACK"
						end
					end
				end
				if goal=="EXTRACT" and target and workspace:GetAttribute("IYSurvivalEvacArmed")==true then
					local delta=root.Position-target.Position
					if Plan.evacuationContains(delta.X,delta.Y,delta.Z) then target=nil end
				end
			end
			local point=target and target.Position or gatePoint
			card.Visible=point~=nil or notice=="OPEN" or notice=="GRID"
			arrow.Visible=point~=nil
			caption.Position=UDim2.fromOffset(point and 33 or 9,0)
			caption.Size=UDim2.new(1,point and -36 or -18,1,0)
			if not point and notice then
				local title=notice=="OPEN" and (fr and "PASSAGE NORD OUVERT" or "NORTH GATE OPEN")
					or (fr and "RÉSEAU ACTIF" or "GRID ONLINE")
				caption.Text=title..(fr and "\nSoins %d · Armure %d" or "\nAid %d · Armor %d")
					:format(Plan.supplyPrice("AID",3),Plan.supplyPrice("ARMOR",3))
			elseif point then
				local delta = point - root.Position
				local cameraRight = camera.CFrame.RightVector
				local right = cameraRight.X*delta.X+cameraRight.Z*delta.Z
				local forward = cameraRight.Z*delta.X-cameraRight.X*delta.Z
				local sector,degrees = Plan.routeSector(right,forward)
				local studs = math.floor(delta.Magnitude+.5)
				arrow.Rotation = degrees
				local name = gatePoint and (fr and "Passage nord ouvert" or "North gate open") or labels[goal]
				if goal == "RELAY" then name ..= index == 1 and " A" or " B" end
				local direction = studs < 4 and (fr and "ici" or "here") or sectors[sector]
				if math.abs(delta.Y)>=7 then
					direction=delta.Y>0 and (fr and "au-dessus" or "above") or (fr and "en dessous" or "below")
				end
				arrow.TextColor3=goal=="RESCUE" and Color3.fromRGB(255,154,135)
					or field and Color3.fromRGB(144,230,195) or Color3.fromRGB(255,209,127)
				if rescue and goal=="RESCUE" then
					if rescue.blocked and math.abs(delta.Y)<7 then
						direction=fr and "contourner" or "go around"
					end
					caption.Text=(fr and "Relever %s · %ds\n%s · %d st" or "Revive %s · %ds\n%s · %d st")
						:format(shortName(rescue.name),math.ceil(rescue.expires-now),direction,studs)
				elseif rack then
					local approach,draw=RackGuide.approach(delta.Magnitude,delta.Y,rackBlocked,fr)
					arrow.Visible=draw
					if not draw then
						caption.Position,caption.Size=UDim2.fromOffset(9,0),UDim2.new(1,-18,1,0)
					end
					local price=rack.missing>0 and (fr and "Manque %d pts" or "Need %d pts"):format(rack.missing)
						or ("%d pts"):format(rack.cost)
					caption.Text=("%s · %s\n%s · %d st"):format(RackOffer.name(rack.id),price,approach or direction,studs)
				elseif notice=="HANDOFF" then
					local code=energized==1 and "A" or "B"
					caption.Text=(fr and "Relais %s rétabli · %s\n%s · %d st" or "Relay %s online · %s\n%s · %d st")
						:format(code,name,direction,studs)
				elseif field then
					caption.Text=("%s · %ds\n%s · %d st"):format(name,math.ceil(field.expires-now),direction,studs)
				else
					caption.Text=("%s · %s · %d st"):format(name,direction,studs)
				end
			end
			task.wait(.18)
		end
	end)
end
