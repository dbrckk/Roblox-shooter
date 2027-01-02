local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Supply=require(Shared.SurvivalFieldSupply)
local AudioPlan=require(Shared.SurvivalAudioPlan)
local Plan=require(Shared.SurvivalPlan)
local Stats=require(script.Parent.SurvivalRunStats)
local Drops={}
local active={}
local registry

local function remove(index)
	local item=table.remove(active,index)
	item.model:Destroy()
end

function Drops.clear()
	for i=#active,1,-1 do remove(i) end
end

local function prune(now)
	for i=#active,1,-1 do
		local item=active[i]
		if now>=item.expires or item.model.Parent~=registry then remove(i) end
	end
end

local function piece(group,name,pos,size,color)
	local p=Instance.new("Part")
	p.Name,p.Position,p.Size,p.Color=name,pos,size,color
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Material=Enum.Material.SmoothPlastic
	p.Parent=group
	return p
end

local function floorPoint(pos)
	local arena=workspace:FindFirstChild("NeonStrikeArena")
	if not arena then return nil end
	local params=RaycastParams.new()
	params.FilterType,params.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	params.RespectCanCollide,params.IgnoreWater=true,true
	local hit=workspace:Raycast(pos+Vector3.new(0,.35,0),Vector3.new(0,-10,0),params)
	return hit and hit.Normal.Y>=.88 and hit.Position or nil
end

local function clearSight(a,point,arena,walls)
	walls.FilterDescendantsInstances={arena}
	local delta=point-a
	return delta.Magnitude<.01 or not workspace:Raycast(a,delta,walls)
end

function Drops.spawn(pos,kind,boss,now,living)
	local profile=Supply.PROFILES[kind]
	if not profile or workspace:GetAttribute("IYSurvivalStage")~="WAVE" then return false end
	prune(now)
	if #active>=Supply.MAX_ACTIVE then
		if not boss then return false end
		local replace
		for i,item in ipairs(active) do if not item.boss then replace=i; break end end
		if not replace then return false end
		local point=floorPoint(pos)
		if not point then return false end
		remove(replace)
		pos=point
	else
		pos=floorPoint(pos)
		if not pos then return false end
	end
	if not registry then
		registry=Instance.new("Folder")
		registry.Name=Supply.FOLDER
		registry.Parent=workspace
	end
	local arena=workspace:FindFirstChild("NeonStrikeArena")
	if not arena then return false end
	local group=Instance.new("Model")
	group.Name=profile.title
	local color=Color3.fromRGB(table.unpack(profile.rgb))
	local anchor=pos+Vector3.new(0,.7,0)
	local base=piece(group,"Supply case",anchor,Vector3.new(2.15,1.42,1.46),Color3.fromRGB(34,52,59))
	piece(group,"Supply rim",anchor+Vector3.new(0,.62,0),Vector3.new(2.22,.19,1.52),color)
	for _,s in ipairs({-1,1}) do
		local at=anchor+Vector3.new(0,.02,s*.754)
		if kind=="AID" then
			piece(group,"Cross horizontal",at,Vector3.new(.61,.14,.08),color)
			piece(group,"Cross vertical",at,Vector3.new(.14,.55,.09),color)
		else
			local diamond=piece(group,"Armor mark",at,Vector3.new(.39,.39,.09),color)
			diamond.CFrame=CFrame.new(at)*CFrame.Angles(0,0,math.pi/4)
		end
	end
	local marker=Instance.new("BillboardGui")
	marker.MaxDistance,marker.Size,marker.StudsOffsetWorldSpace=36,UDim2.fromOffset(128,24),Vector3.new(0,1.30,0)
	marker.Parent=base
	local label=Instance.new("TextLabel")
	label.Size,label.Text=UDim2.fromScale(1,1),profile.marker
	label.BackgroundColor3,label.BackgroundTransparency=Color3.fromRGB(20,33,38),.18
	label.TextColor3,label.Font,label.TextSize=color,Enum.Font.GothamBold,12
	label.Parent=marker
	local prompt=Instance.new("ProximityPrompt")
	prompt.Name,prompt.ObjectText,prompt.ActionText="ShareSupply",profile.title,"Partager / Share"
	prompt.HoldDuration,prompt.MaxActivationDistance,prompt.RequiresLineOfSight=.30,Supply.PICKUP_RADIUS,true
	prompt.Parent=base
	local entry={model=group,expires=now+Supply.TTL,boss=boss}
	group.PrimaryPart=base
	group:SetAttribute("TZFieldKind",kind)
	group:SetAttribute("TZFieldExpiresAt",entry.expires)
	local used=false
	local walls=RaycastParams.new()
	walls.FilterType,walls.RespectCanCollide,walls.IgnoreWater=Enum.RaycastFilterType.Include,true,true
	prompt.Triggered:Connect(function(player)
		local at=workspace:GetServerTimeNow()
		if used or group.Parent~=registry or at>=entry.expires or not Supply.activePhase(workspace:GetAttribute("IYSurvivalStage")) then return end
		local team=living()
		local collector
		for _,t in ipairs(team) do if t.player==player then collector=t;break end end
		if not collector or (collector.root.Position-anchor).Magnitude>Supply.PICKUP_RADIUS
			or not clearSight(collector.root.Position,anchor,arena,walls) then return end
		local gains={}
		for _,t in ipairs(team) do
			local armor=t.player:GetAttribute("IYSurvivalArmor") or 0
			local amount=Supply.gain(kind,t.humanoid.Health,t.humanoid.MaxHealth,armor,Plan.ARMOR_CAPACITY)
			if amount>0 and (t.root.Position-anchor).Magnitude<=Supply.TEAM_RADIUS
				and clearSight(t.root.Position,anchor,arena,walls) then
				table.insert(gains,{member=t,amount=amount,armor=armor})
			end
		end
		if #gains==0 then return end
		used=true
		prompt.Enabled=false
		for _,g in ipairs(gains) do
			local t=g.member
			if kind=="AID" then t.humanoid.Health+=g.amount
			else
				t.player:SetAttribute("IYSurvivalArmor",g.armor+g.amount)
				Stats.note(t.player,"armor",g.amount)
			end
			t.player:SetAttribute("TZSupplyKind",kind)
			t.player:SetAttribute("TZSupplyAmount",math.round(g.amount*10)/10)
			t.player:SetAttribute("TZSupplyUntil",at+AudioPlan.SUPPLY_NOTICE_SECONDS)
		end
		for i,item in ipairs(active) do
			if item==entry then remove(i);break end
		end
	end)
	table.insert(active,entry)
	group.Parent=registry
	task.delay(Supply.TTL+.05,function()
		if group.Parent==registry then
			for i,item in ipairs(active) do if item==entry then remove(i);break end end
		end
	end)
	return true
end
return Drops
