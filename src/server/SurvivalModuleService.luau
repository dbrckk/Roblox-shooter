local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = require(Shared.SurvivalModules)
local Plan = require(Shared.SurvivalPlan)
local Service = {}
local counter = 0
local FrostOwners = setmetatable({}, {__mode="k"})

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
	player:SetAttribute("IYSurvivalComboUntil",nil)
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
	local folder = workspace:FindFirstChild("IronYardSurvivalEnemies")
	if not folder or target.Parent~=folder or target:GetAttribute("IronYardSurvivalEnemy")~=true then return end
	if id=="FROST" then
		if killed or now < (target:GetAttribute("IYFrostReadyAt") or 0) then return end
		FrostOwners[target] = player
		target:SetAttribute("IYFrostUntil",now+Modules.FROST_SECONDS)
		target:SetAttribute("IYFrostReadyAt",now+Modules.FROST_SECONDS+Modules.FROST_RECOVERY)
		return
	end
	if now < (player:GetAttribute("IYSurvivalCoilAt") or 0) then return end
	local owner = FrostOwners[target]
	local chilledUntil = target:GetAttribute("IYFrostUntil") or 0
	local combo = owner~=nil and owner~=player and owner.Parent==Players
		and owner:GetAttribute("IYSurvivalMember")==true and owner:GetAttribute("IYSurvivalModule")=="FROST"
		and now<chilledUntil
	if not killed and not combo then return end
	local root = target:FindFirstChild("HumanoidRootPart")
	if not root then return end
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
	if #closest==0 and not combo then return end
	table.sort(closest,function(a,b) return a.distance<b.distance end)
	local params = RaycastParams.new()
	params.FilterType,params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude,{folder}
	params.RespectCanCollide,params.IgnoreWater = true,true
	-- Consume the chill token once. No proc chaining: these are secondary hits.
	if combo then
		FrostOwners[target] = nil
		if not killed then target:SetAttribute("IYFrostUntil",chilledUntil+Modules.COMBO_EXTEND) end
		local flash = now+Modules.COMBO_HUD_SECONDS
		player:SetAttribute("IYSurvivalComboUntil",flash)
		owner:SetAttribute("IYSurvivalComboUntil",flash)
	end
	local hits = 0
	for _, entry in ipairs(closest) do
		if entry.distance<.001 or not workspace:Raycast(from,entry.delta,params) then
			local before = entry.hum.Health
			entry.hum:TakeDamage(Modules.coilDamage(before,combo))
			if entry.hum.Health<before then hits += 1 end
			if hits>=Modules.COIL_LIMIT then break end
		end
	end
	if combo or hits>0 then
		player:SetAttribute("IYSurvivalCoilAt",now+Modules.COIL_COOLDOWN)
		if not combo then player:SetAttribute("IYSurvivalModuleFlashUntil",now+1.4) end
	end
end
return Service
