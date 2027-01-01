local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = require(Shared.SurvivalModules)
local Plan = require(Shared.SurvivalPlan)
local Service = {}
local counter = 0

function Service.start()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "SurvivalModuleChoice"
	remote.OnServerEvent:Connect(function(player,serial,id)
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local alive = hum ~= nil and hum.Health>0 and not character:GetAttribute("IYSurvivalDowned")
		if not Modules.canSelect(workspace:GetAttribute("IYSurvivalStage"),
			workspace:GetAttribute("IYSurvivalWave"),player:GetAttribute("IYSurvivalMember"),alive,
			player:GetAttribute("IYSurvivalModuleOffer"),serial,id,player:GetAttribute("IYSurvivalModule"),
			workspace:GetServerTimeNow(),workspace:GetAttribute("IYSurvivalDeadline")) then return end
		player:SetAttribute("IYSurvivalModule",id)
		player:SetAttribute("IYSurvivalModuleOffer",nil)
	end)
	remote.Parent = ReplicatedStorage
end

function Service.offer(player)
	counter += 1
	player:SetAttribute("IYSurvivalModuleOffer",counter)
end

function Service.closeOffers()
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("IYSurvivalModuleOffer") ~= nil then
			player:SetAttribute("IYSurvivalModuleOffer",nil)
		end
	end
end

function Service.reset(player)
	player:SetAttribute("IYSurvivalModuleOffer",nil)
	player:SetAttribute("IYSurvivalModule",nil)
	player:SetAttribute("IYSurvivalCoilAt",nil)
	player:SetAttribute("IYSurvivalModuleFlashUntil",nil)
end

function Service.waveClear(player)
	if player:GetAttribute("IYSurvivalModule")=="MEDIC" then
		local armor = player:GetAttribute("IYSurvivalArmor") or 0
		local boosted = Modules.medicArmor(armor,Plan.ARMOR_CAPACITY)
		if boosted > armor then player:SetAttribute("IYSurvivalArmor",boosted) end
	end
end

function Service.onHit(player, target, killed)
	local id = player:GetAttribute("IYSurvivalModule")
	if id~="COIL" and id~="FROST" then return end
	local now = workspace:GetServerTimeNow()
	if id=="FROST" then
		if killed or now < (target:GetAttribute("IYFrostReadyAt") or 0) then return end
		target:SetAttribute("IYFrostUntil",now+Modules.FROST_SECONDS)
		target:SetAttribute("IYFrostReadyAt",now+Modules.FROST_SECONDS+Modules.FROST_RECOVERY)
		return
	end
	if not killed or now < (player:GetAttribute("IYSurvivalCoilAt") or 0) then return end
	local folder = workspace:FindFirstChild("IronYardSurvivalEnemies")
	local root = target:FindFirstChild("HumanoidRootPart")
	if not folder or target.Parent~=folder or not root then return end
	local from = root.Position
	local closest = {}
	for _, model in ipairs(folder:GetChildren()) do
		if model~=target and model:GetAttribute("IronYardSurvivalEnemy")==true then
			local other = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if other and hum and Modules.coilDamage(hum.Health)>0 then
				local delta = other.Position-from
				if delta.Magnitude<=Modules.COIL_RADIUS then
					table.insert(closest,{delta=delta,distance=delta.Magnitude,hum=hum})
				end
			end
		end
	end
	if #closest==0 then return end
	table.sort(closest,function(a,b) return a.distance<b.distance end)
	local params = RaycastParams.new()
	params.FilterType,params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude,{folder}
	params.RespectCanCollide,params.IgnoreWater = true,true
	local hits = 0
	for _, entry in ipairs(closest) do
		if entry.distance<.001 or not workspace:Raycast(from,entry.delta,params) then
			local before = entry.hum.Health
			entry.hum:TakeDamage(Modules.coilDamage(before))
			if entry.hum.Health<before then hits += 1 end
			if hits>=Modules.COIL_LIMIT then break end
		end
	end
	if hits>0 then
		player:SetAttribute("IYSurvivalCoilAt",now+Modules.COIL_COOLDOWN)
		player:SetAttribute("IYSurvivalModuleFlashUntil",now+1.4)
	end
end
return Service
