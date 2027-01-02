-- Authoritative co-op rescue. No client remote is used to set health or points.
local Players = game:GetService("Players")
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalPlan)
local Modules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalModules)
local RunStats = require(script.Parent.SurvivalRunStats)
local HelpView = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalCrewRescueView)
local Rescue = {}
Rescue.__index = Rescue

function Rescue.new(isMember, hasStandingAlly)
	return setmetatable({pending={}, rewarded={},assistByPlayer={},isMember=isMember,hasStandingAlly=hasStandingAlly},Rescue)
end

function Rescue:beginWave()
	table.clear(self.rewarded)
end

function Rescue:confirmManualRevive(rescuer, player)
	RunStats.note(rescuer,"revives")
	local untilTime = workspace:GetServerTimeNow()+Plan.RESCUE_NOTICE
	player:SetAttribute("IYSurvivalReviveNoticeUntil",untilTime)
	local award = 0
	if not self.rewarded[rescuer] then
		self.rewarded[rescuer] = true
		award = Plan.RESCUE_AWARD
		local points = rescuer:GetAttribute("IYSurvivalPoints") or 0
		rescuer:SetAttribute("IYSurvivalPoints",points+award)
	end
	rescuer:SetAttribute("IYSurvivalRescueAward",award)
	rescuer:SetAttribute("IYSurvivalRescueNoticeUntil",untilTime)
end

function Rescue:isDown(player)
	return self.pending[player] ~= nil
end

local function clearHelp(self,e)
	local help=e.help
	if not help then return end
	e.help=nil
	if self.assistByPlayer[help.player]==e then
		self.assistByPlayer[help.player]=nil
		if help.character.Parent then help.character:SetAttribute("TZRescueWorkingUntil",nil) end
	end
	if e.character.Parent then
		e.character:SetAttribute("TZRescueHelpUntil",nil)
		e.character:SetAttribute("TZRescueHelper",nil)
	end
end

function Rescue:resolve(player, outcome, shield)
	local e = self.pending[player]
	if not e then return end
	self.pending[player] = nil
	clearHelp(self,e)
	e.prompt:Destroy()
	if player.Parent == Players then player:SetAttribute("IYSurvivalDownUntil",nil) end
	if e.character.Parent then
		e.character:SetAttribute("IYSurvivalDowned",nil)
		if e.root.Parent then e.root.Anchored = e.wasAnchored end
		if e.humanoid.Parent then
			e.humanoid.AutoRotate = e.wasAutoRotate
			if player.Character == e.character and e.humanoid.Health > 0 then
				if outcome == "revive" then
					e.humanoid.Health = math.min(e.humanoid.MaxHealth,45)
					e.character:SetAttribute("NeonSpawnProtectedUntil", workspace:GetServerTimeNow()+(shield or 3))
				elseif outcome == "expire" then
					e.humanoid.Health = 0
				end
			end
		end
	end
end

function Rescue:finish(revive)
	local players = {}
	for player in pairs(self.pending) do table.insert(players,player) end
	for _, player in ipairs(players) do self:resolve(player,revive and "revive" or "expire") end
end

local function canReach(rescuer, e)
	local character = rescuer.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or not e.root.Parent then return false end
	local offset = e.root.Position-root.Position
	if not Plan.withinRescueWindow(workspace:GetServerTimeNow(), e.deadline, offset.Magnitude) then
		return false
	end
	if offset.Magnitude < .001 then return true end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = {character,e.character}
	ray.RespectCanCollide, ray.IgnoreWater = true,true
	return not workspace:Raycast(root.Position,offset,ray)
end

local function validHelper(self,help,now)
	return now<help.untilTime and help.player.Parent==Players and help.player.Character==help.character
		and not self.pending[help.player] and self.isMember(help.player)
		and workspace:GetAttribute("NeonMatchPhase")=="LIVE"
end

function Rescue:tick(now)
	local due = {}
	for player, e in pairs(self.pending) do
		if player.Parent ~= Players or player.Character ~= e.character
			or not e.root.Parent or e.humanoid.Health <= 0 or now >= e.deadline then
			table.insert(due,player)
		elseif e.help then
			local h=e.help
			if not validHelper(self,h,now) then
				clearHelp(self,e)
			elseif now>=h.checkAt then
				h.checkAt=now+HelpView.RECHECK
				if not canReach(h.player,e) then clearHelp(self,e) end
			end
		end
	end
	for _, player in ipairs(due) do self:resolve(player,"expire") end
end

function Rescue:hit(target, amount, now)
	local player, char, hum, root = target.player,target.character,target.humanoid,target.root
	if not player or not self.isMember(player) or self.pending[player]
		or player.Character ~= char or hum.Health <= 0 then return end
	if char:FindFirstChildOfClass("ForceField") then return end
	local armor = player:GetAttribute("IYSurvivalArmor") or 0
	local healthDamage, armorLeft = Plan.splitDamage(amount,armor)
	if armorLeft ~= armor then player:SetAttribute("IYSurvivalArmor",armorLeft) end
	amount = healthDamage
	if hum.Health > amount or not self.hasStandingAlly(player) then
		hum:TakeDamage(amount)
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SurvivalRescue"
	prompt.ObjectText = player.DisplayName
	prompt.ActionText = "Relever / Revive"
	prompt.MaxActivationDistance = Plan.RESCUE_REACH
	prompt.HoldDuration = Plan.RESCUE_HOLD
	prompt.RequiresLineOfSight = true
	local priorHelp=self.assistByPlayer[player]
	if priorHelp then clearHelp(self,priorHelp) end
	local e = {character=char,humanoid=hum,root=root,prompt=prompt,deadline=now+Plan.BLEEDOUT,
		wasAnchored=root.Anchored,wasAutoRotate=hum.AutoRotate}
	self.pending[player] = e
	RunStats.note(player,"downs")
	hum.Health, hum.AutoRotate, root.Anchored = 1,false,true
	char:SetAttribute("IYSurvivalDowned",true)
	player:SetAttribute("IYSurvivalDownUntil",e.deadline)
	-- The hold is tracked by the server, independently from the HUD.
	-- Accept a bounded delivery gap between completion and release.
	prompt.PromptButtonHoldBegan:Connect(function(rescuer)
		local clock=workspace:GetServerTimeNow()
		if e.help and (not validHelper(self,e.help,clock) or not canReach(e.help.player,e)) then clearHelp(self,e) end
		if rescuer==player or self.pending[player]~=e or self.pending[rescuer] or e.help
			or self.assistByPlayer[rescuer] or rescuer.Parent~=Players
			or workspace:GetAttribute("NeonMatchPhase")~="LIVE" or e.deadline-clock<Plan.RESCUE_HOLD
			or not self.isMember(rescuer) or not self.isMember(player) or player.Character~=char
			or hum.Health<=0 or not canReach(rescuer,e) then return end
		local untilTime=clock+Plan.RESCUE_HOLD+HelpView.NET_GRACE
		local helper=rescuer.Character
		e.help={player=rescuer,character=helper,untilTime=untilTime,
			readyAt=clock+Plan.RESCUE_HOLD-.06,checkAt=clock+HelpView.RECHECK}
		self.assistByPlayer[rescuer]=e
		helper:SetAttribute("TZRescueWorkingUntil",untilTime)
		char:SetAttribute("TZRescueHelper",rescuer.UserId)
		char:SetAttribute("TZRescueHelpUntil",untilTime)
	end)
	prompt.PromptButtonHoldEnded:Connect(function(rescuer)
		local help=e.help
		if self.pending[player]==e and help and help.player==rescuer then
			if workspace:GetServerTimeNow()<help.readyAt then clearHelp(self,e) end
		end
	end)
	prompt.Triggered:Connect(function(rescuer)
		local now=workspace:GetServerTimeNow()
		local help=e.help
		if not help or help.player~=rescuer or not validHelper(self,help,now) or now<help.readyAt then return end
		if rescuer == player or self.pending[player] ~= e or self.pending[rescuer]
			or workspace:GetAttribute("NeonMatchPhase") ~= "LIVE"
			or not self.isMember(rescuer) or not self.isMember(player)
			or player.Character ~= char or hum.Health <= 0 or not canReach(rescuer,e) then return end
		local ally = rescuer.Character
		local allyHum = ally and ally:FindFirstChildOfClass("Humanoid")
		-- An obsolete prompt must not credit a changed or removed character.
		if not char.Parent or not hum.Parent or not allyHum or allyHum.Health <= 0 then return end
		local shield = Modules.has(rescuer,"MEDIC") and Modules.MEDIC_SHIELD or 3
		self:resolve(player,"revive",shield)
		self:confirmManualRevive(rescuer,player)
	end)
	prompt.Parent = root
end

return Rescue
