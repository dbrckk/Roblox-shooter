local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalHallPlan)
local Art={}
local STEEL=Color3.fromRGB(37,54,64)
local INK=Color3.fromRGB(24,33,43)
local WHITE=Color3.fromRGB(245,239,221)
local BLUE=Color3.fromRGB(142,210,232)
local AMBER=Color3.fromRGB(235,166,101)
local TEAL=Color3.fromRGB(142,226,210)

local function piece(group,name,size,cf,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p:SetAttribute("NeonArtTier","Core")
	p.Parent=group
	return p
end
local function rect(parent,x,y,w,h,color)
	local f=Instance.new("Frame")
	f.Position,f.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	f.BackgroundColor3,f.BorderSizePixel=color,0
	f.Parent=parent
end
local function copy(parent,text,x,y,w,h,color,size)
	local l=Instance.new("TextLabel")
	l.Position,l.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	l.Text,l.TextColor3,l.TextSize=text,color,size
	l.Font,l.BackgroundTransparency,l.TextXAlignment=Enum.Font.GothamBold,1,Enum.TextXAlignment.Left
	l.TextWrapped=true
	l.Parent=parent
	return l
end

local function lane(folder,collider,index,info)
	local side=info.side
	local pos=collider.Position
	-- Suspended bus rail over the edge of the lane, far from head-height.
	local cable=Vector3.new(pos.X-side*7,16.75,pos.Z)
	piece(folder,"Sorter bus housing "..info.name,Vector3.new(1.6,.70,68),
		CFrame.new(cable),STEEL,Enum.Material.Metal)
	local bulbs,displays={},{}
	for bay,z in ipairs(Plan.BAY_Z) do
		piece(folder,"Sorter conduit yoke "..info.name..bay,Vector3.new(.23,4.2,.26),
			CFrame.new(cable.X,18.86,z),STEEL,Enum.Material.Metal)
		local diffuser=piece(folder,"Sorter strip "..info.name..bay,Vector3.new(1.3,.085,6.8),
			CFrame.new(cable.X,16.37,z),AMBER,Enum.Material.Neon)
		table.insert(bulbs,diffuser)

		local px,y,pz=Plan.board(pos.X,8.35,z,side)
		local center=Vector3.new(px,y,pz)
		local panel=piece(folder,"Sorter panel "..info.name..bay,Vector3.new(9.3,3.8,.22),
			CFrame.lookAt(center,center+Vector3.new(-side,0,0)),INK,Enum.Material.Metal)
		local gui=Instance.new("SurfaceGui")
		gui.Name,gui.Face,gui.CanvasSize="SortBaySign",Enum.NormalId.Front,Vector2.new(440,180)
		gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,.14,74
		gui.Parent=panel
		rect(gui,0,0,12,180,BLUE)
		rect(gui,24,16,101,148,STEEL)
		copy(gui,info.name..bay,31,23,88,84,WHITE,38)
		copy(gui,"03  /  HALL",32,119,90,32,BLUE,14)
		copy(gui,info.fr.." / "..info.en,140,11,282,76,WHITE,22)
		rect(gui,140,91,276,2,STEEL)
		local status=copy(gui,"",140,104,282,58,AMBER,17)
		table.insert(displays,status)
	end
	return function(mask)
		local powered=Plan.circuit(mask,index)
		for _,lamp in ipairs(bulbs) do lamp.Color=powered and TEAL or AMBER end
		for _,label in ipairs(displays) do
			label.TextColor3=powered and TEAL or AMBER
			label.Text=powered and ("CIRCUIT "..info.name.." ACTIF / ONLINE")
				or ("CIRCUIT "..info.name.." EN ATTENTE / STANDBY")
		end
	end
end

function Art.build(arena)
	local group=Instance.new("Folder")
	group.Name="TERMINAL ZÉRO / sorting circuitry"
	group.Parent=arena
	local updates={}
	for index,info in ipairs(Plan.CIRCUITS) do
		local suffix=info.side==-1 and "west wall" or "east wall"
		local wall=arena:FindFirstChild("WAREHOUSE / "..suffix)
		-- Native collision remains authoritative even if the fitted visual skin mounted.
		if wall and wall:IsA("BasePart") and wall.CanCollide then
			local p,s=wall.Position,wall.Size
			if Plan.wallMatches(info.side,p.X,p.Y,p.Z,s.X,s.Y,s.Z,wall.CFrame.RightVector.X)
				and wall.CFrame.UpVector.Y>.998 then
				table.insert(updates,lane(group,wall,index,info))
			end
		end
	end
	group:SetAttribute("TZSorterCircuits",#updates)
	if #updates==0 then return end
	local function refresh()
		local mask=workspace:GetAttribute("IYSurvivalRelayMask")
		for _,apply in ipairs(updates) do apply(mask) end
	end
	local connector=workspace:GetAttributeChangedSignal("IYSurvivalRelayMask"):Connect(refresh)
	group.Destroying:Connect(function() connector:Disconnect() end)
	refresh()
end

return Art
