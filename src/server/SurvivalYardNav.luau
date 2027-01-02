local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Policy=require(Shared.SurvivalYardNavPlan)
local Passages=require(Shared.SurvivalYardPassages)
local Nav={}
local lastArena,group,ray
local portals={}
local tick,queries=0,0

local function scan(arena)
	lastArena=arena
	table.clear(portals)
	group=arena and arena:FindFirstChild("TERMINAL ZÉRO / yard crossings")
	ray=nil
	if not group then return end
	for _,m in ipairs(group:GetChildren()) do
		if m:IsA("Folder") then
			local x,z=m:GetAttribute("TZCrossingX"),m:GetAttribute("TZCrossingZ")
			local count=0
			for _,p in ipairs(m:GetChildren()) do
				if p:IsA("BasePart") and p.CanCollide then count+=1 end
			end
			if count==3 and type(x)=="number" and type(z)=="number" and Passages.candidate({x=x,z=z}) then
				table.insert(portals,{x=x,z=z,model=m})
			end
		end
	end
	ray=RaycastParams.new()
	ray.FilterType,ray.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	ray.RespectCanCollide,ray.IgnoreWater=true,true
end

local function point(v) return {x=v.X,y=v.Y,z=v.Z} end

local function clear(a,b,radius)
	local dx,dz=b.x-a.x,b.z-a.z
	local distance=math.sqrt(dx*dx+dz*dz)
	if distance<.05 then return true end
	local direction=Vector3.new(dx,0,dz)
	for _,s in ipairs({0,-1,1}) do
		local offset=s*radius
		local start=Vector3.new(a.x-dz/distance*offset,2.4,a.z+dx/distance*offset)
		if workspace:Raycast(start,direction,ray) then return false end
	end
	return true
end

function Nav.clear(enemy)
	enemy.yardRoute,enemy.yardAt=nil,nil
end

function Nav.advance(enemy,target,now,direct)
	local arena=workspace:FindFirstChild("NeonStrikeArena")
	if lastArena~=arena or (group and group.Parent~=arena) then scan(arena) end
	if not ray or #portals==0 then return nil,false end
	local a,b=point(enemy.root.Position),point(target.root.Position)
	local radius=1.6*math.max(1,enemy.spec.scale or 1)
	local route=enemy.yardRoute
	if route then
		local moved=(b.x-route.target.x)^2+(b.z-route.target.z)^2
		if now>=route.expires or moved>64 or route.portal.model.Parent~=group
			or not Policy.near(route.portal,a,b) then
			enemy.yardRoute,route=nil,nil
		end
	end
	if route then
		local p=route.points[route.step]
		local advanced=false
		while p and Policy.arrived(p.x-a.x,0,p.z-a.z) do
			route.step+=1
			p=route.points[route.step]
			route.gap=nil
			advanced=true
		end
		local progressed=advanced and (a.x-route.last.x)^2+(a.z-route.last.z)^2>=.64
		if progressed then route.last=a end
		if p then
			if now>=route.recheck then
				route.recheck=now+Policy.RETRY
				if not clear(a,p,radius) then
					enemy.yardRoute=nil
					return nil,false
				end
			end
			local gap=math.sqrt((p.x-a.x)^2+(p.z-a.z)^2)
			if not route.gap then route.gap=gap
			elseif gap<route.gap-.8 then route.gap=gap; route.last=a; progressed=true end
			return Vector3.new(p.x,a.y,p.z),progressed
		end
		enemy.yardRoute=nil
		return nil,progressed
	end
	if direct or now<(enemy.yardAt or 0) then return nil,false end
	if tick~=now then tick,queries=now,0 end
	if queries>=1 then return nil,false end
	for _,portal in ipairs(portals) do
		if portal.model.Parent==group and Policy.near(portal,a,b) then
			queries+=1
			enemy.yardAt=now+Policy.RETRY
			local points=Policy.find(portal,a,b,radius,clear)
			if points then
				enemy.yardRoute={portal=portal,points=points,target=b,step=1,last=a,
					recheck=now+Policy.RETRY,expires=now+Policy.TTL}
				return Vector3.new(points[1].x,a.y,points[1].z),false
			end
			break
		end
	end
	return nil,false
end
return Nav
