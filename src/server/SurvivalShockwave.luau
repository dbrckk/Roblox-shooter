-- Fictional enemy attack: warn from a fixed point, then check current positions and cover.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.SurvivalPlan)
local Shockwave = {}

local function mark(enemy, at)
	local part = Instance.new("Part")
	part.Name = "Breaker warning"
	part.Shape,part.Material = Enum.PartType.Cylinder,Enum.Material.Neon
	part.Size = Vector3.new(.06,Plan.SHOCK_RADIUS*2,Plan.SHOCK_RADIUS*2)
	part.CFrame = CFrame.new(at+Vector3.new(0,.1,0))*CFrame.Angles(0,0,math.pi/2)
	part.Color,part.Transparency = Color3.fromRGB(255,144,72),.58
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow = true,false,false,false,false
	part.Parent = enemy.model
	return part
end

function Shockwave.update(enemy, team, best, direct, now, rescue)
	local pending = enemy.shock
	if pending then
		if now < pending.deadline then return true end
		enemy.shock = nil
		workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil)
		enemy.shockReady = now+Plan.SHOCK_RECOVERY
		pending.marker:Destroy()
		enemy.model:SetAttribute("IYAttackWindupUntil",nil)
		enemy.model:SetAttribute("IYAttackSwingAt",now)
		enemy.model:SetAttribute("TZBossReleaseAt",now)
		enemy.attackAt = math.max(enemy.attackAt,now+.65)
		if enemy.humanoid.Health <= 0 then return true end

		local from = pending.origin
		for _, t in ipairs(team) do
			local protection = t.character:GetAttribute("NeonSpawnProtectedUntil")
			local offset = t.root.Position-from
			if Plan.shockwaveWithin(offset.X,offset.Y,offset.Z)
				and (type(protection)~="number" or protection<=now)
				and not rescue:isDown(t.player) and t.humanoid.Health>0 then
				enemy.sight.FilterDescendantsInstances = {enemy.model.Parent,t.character}
				if offset.Magnitude<.001 or not workspace:Raycast(from,offset,enemy.sight) then
					rescue:hit(t,enemy.spec.shockwave,now)
				end
			end
		end
		return true
	end

	if enemy.windupUntil or not best or not direct or now < (enemy.shockReady or 0) then return false end
	local offset = best.root.Position-enemy.root.Position
	if not Plan.shockwaveWithin(offset.X,offset.Y,offset.Z) then return false end
	local arena = workspace:FindFirstChild("NeonStrikeArena")
	if not arena then return false end
	local floorRay = RaycastParams.new()
	floorRay.FilterType,floorRay.FilterDescendantsInstances = Enum.RaycastFilterType.Include,{arena}
	floorRay.RespectCanCollide,floorRay.IgnoreWater = true,true
	local floor = workspace:Raycast(enemy.root.Position,Vector3.new(0,-9,0),floorRay)
	if not floor or floor.Normal.Y<.65 then return false end
	local from = floor.Position+Vector3.new(0,3,0)
	offset = best.root.Position-from
	if not Plan.shockwaveWithin(offset.X,offset.Y,offset.Z) then return false end

	local deadline = now+Plan.SHOCK_WINDUP
	enemy.shock = {origin=from,deadline=deadline,marker=mark(enemy,floor.Position)}
	workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,Plan.encodeDanger("B",deadline,from))
	enemy.model:SetAttribute("IYAttackWindupAt",now)
	enemy.model:SetAttribute("TZBossCueAt",now)
	enemy.model:SetAttribute("IYAttackWindupUntil",deadline)
	enemy.humanoid:MoveTo(enemy.root.Position)
	return true
end

return Shockwave
