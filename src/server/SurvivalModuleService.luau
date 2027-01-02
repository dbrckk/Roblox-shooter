local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = require(Shared.SurvivalModules)
local Plan = require(Shared.SurvivalPlan)
local RunStats = require(script.Parent.SurvivalRunStats)
local Service = {}
local counter = 0
local late=setmetatable({}, {__mode="k"})
local FrostOwners = setmetatable({}, {__mode="k"})

function Service.start()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "SurvivalModuleChoice"
	remote.OnServerEvent:Connect(function(player,serial,id)
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local alive = hum ~= nil and hum.Health>0 and not character:GetAttribute("IYSurvivalDowned")
		local wave = workspace:GetAttribute("IYSurvivalWave")
		local offered=player:GetAttribute(Modules.OFFER_SLOT)
		local slot=Modules.offerSlot(wave,offered)
		if not slot or player:GetAttribute("IYSurvivalDeploying")==true
			or player:GetAttribute("IYSurvivalModuleOfferWave")~=wave then return end
		local first = slot==Modules.slot(4) and player:GetAttribute("IYSurvivalModule") or nil
		if not Modules.canSelect(workspace:GetAttribute("IYSurvivalStage"),wave,
			player:GetAttribute("IYSurvivalMember"),alive,player:GetAttribute("IYSurvivalModuleOffer"),
			serial,id,player:GetAttribute(slot),first,workspace:GetServerTimeNow(),
			workspace:GetAttribute("IYSurvivalDeadline"),offered) then return end
		player:SetAttribute(slot,id)
		player:SetAttribute("IYSurvivalModuleOffer",nil)
		player:SetAttribute("IYSurvivalModuleOfferWave",nil)
		player:SetAttribute(Modules.OFFER_SLOT,nil)
	end)
	remote.Parent = ReplicatedStorage
end

local function offerSlot(player,wave,slot)
	if not slot or player:GetAttribute(slot) or player:GetAttribute("IYSurvivalModuleOffer")~=nil then return false end
	counter += 1
	player:SetAttribute(Modules.OFFER_SLOT,slot)
	player:SetAttribute("IYSurvivalModuleOfferWave",wave)
	player:SetAttribute("IYSurvivalModuleOffer",counter)
	return true
end

function Service.offer(player,wave)
	return offerSlot(player,wave,Modules.slot(wave))
end

function Service.markLate(player)
	late[player]=0
end

function Service.offerLate(player,wave)
	if late[player]==nil or late[player]==wave then return false end
	local slot=Modules.lateSlot(wave,player:GetAttribute(Modules.slot(2)),player:GetAttribute(Modules.slot(4)))
	if not offerSlot(player,wave,slot) then return false end
	late[player]=wave
	return true
end

function Service.closeOffers()
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("IYSurvivalModuleOffer") ~= nil then
			player:SetAttribute("IYSurvivalModuleOffer",nil)
			player:SetAttribute("IYSurvivalModuleOfferWave",nil)
			player:SetAttribute(Modules.OFFER_SLOT,nil)
		end
	end
end

function Service.reset(player)
	late[player]=nil
	player:SetAttribute(Modules.OFFER_SLOT,nil)
	player:SetAttribute("IYSurvivalModuleOffer",nil)
	player:SetAttribute("IYSurvivalModule",nil)
	player:SetAttribute("IYSurvivalModuleSecondary",nil)
	player:SetAttribute("IYSurvivalModuleOfferWave",nil)
	player:SetAttribute("IYSurvivalCoilAt",nil)
	player:SetAttribute("IYSurvivalModuleFlashUntil",nil)
	player:SetAttribute("IYSurvivalComboUntil",nil)
	player:SetAttribute("TZBuildWaveSpent",nil)
	player:SetAttribute("TZBuildNoticeUntil",nil)
	player:SetAttribute("TZBuildAmount",nil)
	player:SetAttribute("TZBuildNotice",nil)
end

function Service.waveClear(player)
	if Modules.has(player,"MEDIC") then
		local armor = player:GetAttribute("IYSurvivalArmor") or 0
		local boosted = Modules.medicArmor(armor,Plan.ARMOR_CAPACITY)
		if boosted > armor then
			player:SetAttribute("IYSurvivalArmor",boosted)
			RunStats.note(player,"armor",boosted-armor)
		end
	end
end

local function applyBuild(player,id,now)
	local wave=workspace:GetAttribute("IYSurvivalWave")
	if workspace:GetAttribute("IYSurvivalStage")~="WAVE" or player:GetAttribute("IYSurvivalMember")~=true
		or type(wave)~="number" or wave<1 or player:GetAttribute("TZBuildWaveSpent")==wave then return end
	local character=player.Character
	local hum=character and character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health<=0 or character:GetAttribute("IYSurvivalDowned")==true then return end
	local amount
	if id=="CAPACITOR" then
		local armor=player:GetAttribute("IYSurvivalArmor") or 0
		amount=Modules.refill(armor,Plan.ARMOR_CAPACITY,Modules.CAPACITOR_ARMOR)
		if amount<=0 then return end
		player:SetAttribute("IYSurvivalArmor",armor+amount)
		RunStats.note(player,"armor",amount)
	elseif id=="CRYO" then
		amount=Modules.refill(hum.Health,hum.MaxHealth,Modules.CRYO_HEAL)
		if amount<=0 then return end
		hum.Health+=amount
	else return end
	player:SetAttribute("TZBuildWaveSpent",wave)
	player:SetAttribute("TZBuildNotice",id)
	player:SetAttribute("TZBuildAmount",math.round(amount*10)/10)
	player:SetAttribute("TZBuildNoticeUntil",now+2.4)
	RunStats.note(player,"combos")
end

function Service.onHit(player, target, killed)
	local coil,frost = Modules.has(player,"COIL"),Modules.has(player,"FROST")
	if not coil and not frost then return end
	local now = workspace:GetServerTimeNow()
	local folder = workspace:FindFirstChild("IronYardSurvivalEnemies")
	if not folder or target.Parent~=folder or target:GetAttribute("IronYardSurvivalEnemy")~=true then return end

	-- Read the prior chill before this hit can apply a new one. A solo combo
	-- therefore needs a second confirmed hit, not the initial frost hit.
	local owner = FrostOwners[target]
	local chilledUntil = target:GetAttribute("IYFrostUntil") or 0
	local build=Modules.loadout(player)
	if build=="CRYO" and killed and now<chilledUntil then
		applyBuild(player,build,now)
	end
	local combo = owner~=nil and owner.Parent==Players and owner:GetAttribute("IYSurvivalMember")==true
		and Modules.has(owner,"FROST") and now<chilledUntil
	if frost and not killed and now >= (target:GetAttribute("IYFrostReadyAt") or 0) then
		FrostOwners[target] = player
		RunStats.note(player,"frost")
		target:SetAttribute("IYFrostUntil",now+Modules.FROST_SECONDS)
		target:SetAttribute("IYFrostReadyAt",now+Modules.FROST_SECONDS+Modules.FROST_RECOVERY)
	end
	if not coil or now < (player:GetAttribute("IYSurvivalCoilAt") or 0) then return end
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
		RunStats.note(player,"combos")
		if owner~=player then
			owner:SetAttribute("IYSurvivalComboUntil",flash)
			RunStats.note(owner,"combos")
		end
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
	if hits>0 then
		RunStats.note(player,"pulse",hits)
		if build=="CAPACITOR" then applyBuild(player,build,now) end
	end
	if combo or hits>0 then
		player:SetAttribute("IYSurvivalCoilAt",now+Modules.COIL_COOLDOWN)
		if not combo then player:SetAttribute("IYSurvivalModuleFlashUntil",now+1.4) end
	end
end
return Service
