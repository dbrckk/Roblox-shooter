-- Déphaseur: mark fixed patches of floor, then evaluate who remained inside.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalPlan)
local Fracture={}

local function makeMarker(enemy,at)
	local marker=Instance.new("Folder")
	marker.Name="Phase fracture warning"
	marker.Parent=enemy.model
	local p=Instance.new("Part")
	p.Name="Violet area"
	p.Shape,p.Material=Enum.PartType.Cylinder,Enum.Material.Neon
	p.Color,p.Transparency=Color3.fromRGB(192,134,255),.56
	p.Size=Vector3.new(.08,Plan.FRACTURE_RADIUS*2,Plan.FRACTURE_RADIUS*2)
	p.CFrame=CFrame.new(at+Vector3.new(0,.11,0))*CFrame.Angles(0,0,math.pi/2)
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Parent=marker
	for _,yaw in ipairs({-math.pi/4,math.pi/4}) do
		local glyph=Instance.new("Part")
		glyph.Name="Fracture X"
		glyph.Size=Vector3.new(.23,.075,4.2)
		glyph.CFrame=CFrame.new(at+Vector3.new(0,.177,0))*CFrame.Angles(0,yaw,0)
		glyph.Color,glyph.Material=Color3.fromRGB(247,223,255),Enum.Material.Neon
		glyph.Anchored,glyph.CanCollide,glyph.CanQuery,glyph.CanTouch,glyph.CastShadow=true,false,false,false,false
		glyph.Parent=marker
	end
	return marker
end

local function floorPoint(root,params)
	local result=workspace:Raycast(root.Position,Vector3.new(0,-8,0),params)
	return result and result.Normal.Y>=.96 and result.Position or nil
end

local function visibleFrom(enemy,target)
	local from=enemy.head.Position
	enemy.sight.FilterDescendantsInstances={enemy.model.Parent,target.character}
	return not workspace:Raycast(from,target.root.Position-from,enemy.sight)
end

function Fracture.update(enemy,team,best,direct,now,rescue)
	local pending=enemy.fracture
	if pending then
		if now<pending.deadline then return true end
		enemy.fracture=nil
		workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,nil)
		enemy.fractureReady=now+Plan.FRACTURE_RECOVERY
		enemy.model:SetAttribute("IYAttackWindupUntil",nil)
		enemy.model:SetAttribute("IYAttackSwingAt",now)
		enemy.model:SetAttribute("TZBossReleaseAt",now)
		enemy.attackAt=math.max(enemy.attackAt,now+.8)
		for _,spot in ipairs(pending.spots) do spot.marker:Destroy() end
		if enemy.humanoid.Health<=0 then return true end
		for _,t in ipairs(team) do
			local protected=t.character:GetAttribute("NeonSpawnProtectedUntil")
			if t.humanoid.Health<=0 or rescue:isDown(t.player)
				or (type(protected)=="number" and now<protected) then continue end
			for _,spot in ipairs(pending.spots) do
				local delta=t.root.Position-(spot.point+Vector3.new(0,3,0))
				if Plan.fractureContains(delta.X,delta.Y,delta.Z) then
					rescue:hit(t,enemy.spec.fracture,now)
					break -- a player can never take two hits per cast
				end
			end
		end
		return true
	end

	if enemy.windupUntil or not best or not direct or now<(enemy.fractureReady or 0) then return false end
	local distance=(best.root.Position-enemy.root.Position).Magnitude
	if not Plan.fractureRange(distance) then return false end
	local arena=workspace:FindFirstChild("NeonStrikeArena")
	if not arena then return false end
	local params=RaycastParams.new()
	params.FilterType,params.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	params.RespectCanCollide,params.IgnoreWater=true,true
	local primary=floorPoint(best.root,params)
	if not primary then return false end
	local spots={{point=primary,marker=makeMarker(enemy,primary)}}
	local second,nearest=nil,math.huge
	for _,t in ipairs(team) do
		if t~=best and t.humanoid.Health>0 and not rescue:isDown(t.player) then
			local d=(t.root.Position-enemy.root.Position).Magnitude
			if d<nearest and Plan.fractureRange(d) and visibleFrom(enemy,t) then
				local point=floorPoint(t.root,params)
				if point and Plan.fractureSeparated(point.X-primary.X,point.Z-primary.Z) then
					second,nearest=point,d
				end
			end
		end
	end
	if second then table.insert(spots,{point=second,marker=makeMarker(enemy,second)}) end
	local deadline=now+Plan.FRACTURE_WINDUP
	enemy.fracture={deadline=deadline,spots=spots}
	enemy.model:SetAttribute("IYAttackWindupAt",now)
	enemy.model:SetAttribute("TZBossCueAt",now)
	enemy.model:SetAttribute("IYAttackWindupUntil",deadline)
	workspace:SetAttribute("IYPhaseWarningUntil",deadline)
	local offset3=Vector3.new(0,3,0)
	workspace:SetAttribute(Plan.BOSS_DANGER_ATTRIBUTE,Plan.encodeDanger("F",deadline,primary+offset3,second and second+offset3))
	enemy.humanoid:MoveTo(enemy.root.Position)
	return true
end

return Fracture
