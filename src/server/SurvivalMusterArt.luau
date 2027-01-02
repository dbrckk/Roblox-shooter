local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalMusterPlan)
local Gate=require(Shared.SurvivalGatePlan)
local Art={}
local mountByBoard={}
local DEFENSE_OFFSETS={["G-01"]={-52,-13},["G-02"]={44,-18},["L-01"]={-38,-21},["S-01"]={36,8}}
local colors={
	INK=Color3.fromRGB(20,30,37), PANEL=Color3.fromRGB(28,43,51), WHITE=Color3.fromRGB(249,241,219),
	HALL=Color3.fromRGB(125,200,225), DOCK=Color3.fromRGB(190,166,229),
	FREIGHT=Color3.fromRGB(84,107,117), RELAY=Color3.fromRGB(237,174,113),
	EXIT=Color3.fromRGB(137,224,190), AID=Color3.fromRGB(192,244,204),
}
local function rect(parent,x,y,w,h,color,angle)
	local f=Instance.new("Frame")
	f.AnchorPoint=Vector2.new(.5,.5)
	f.Position,f.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	f.BackgroundColor3,f.Rotation,f.BorderSizePixel=color,angle or 0,0
	f.Parent=parent
	return f
end
local function label(parent,text,x,y,w,h,color,size)
	local l=Instance.new("TextLabel")
	l.Position,l.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	l.Text,l.TextColor3,l.TextSize=text,color,size
	l.Font,l.BackgroundTransparency,l.TextXAlignment=Enum.Font.GothamBold,1,Enum.TextXAlignment.Left
	l.TextWrapped=true
	l.Parent=parent
	return l
end
local function gui(part,face,w,h,range)
	local g=Instance.new("SurfaceGui")
	g.Name="MusterWayfinding"
	g.Face,g.CanvasSize,g.MaxDistance=face,Vector2.new(w,h),range
	g.LightInfluence,g.AlwaysOnTop=.12,false
	g.Parent=part
	return g
end
local function line(parent,a,b,color,width)
	local dx,dy=b[1]-a[1],b[2]-a[2]
	rect(parent,(a[1]+b[1])/2,(a[2]+b[2])/2,math.sqrt(dx*dx+dy*dy),width,color,math.deg(math.atan2(dy,dx)))
end
local function emblem(surface,p,code,color,offsetX,offsetY)
	local x,y=Plan.toBoard(p.x,p.z)
	local px,py=x+offsetX,y+offsetY
	line(surface,{x,y},{px,py},color,3)
	rect(surface,x,y,9,9,color,45)
	rect(surface,px,py,28,24,colors.INK)
	label(surface,code,px-9,py-10,23,20,color,15)
end

function Art.board(physicalSign,title)
	local g=gui(physicalSign,Enum.NormalId.Front,1120,520,82)
	rect(g,560,260,1120,520,colors.INK)
	rect(g,560,8,1120,16,colors.EXIT)
	label(g,title,30,18,680,51,colors.WHITE,40)
	label(g,"PLAN DE SECTEUR / SECTOR MAP",744,29,346,32,colors.EXIT,21)
	local map=rect(g,342,274,628,404,colors.PANEL)
	-- Move the diagram to the left-hand field while retaining its map coordinates.
	map.AnchorPoint,map.Position=Vector2.new(0,0),UDim2.fromOffset(28,72)
	local drawing=Instance.new("Frame")
	drawing.BackgroundTransparency,drawing.Size,drawing.Position=1,UDim2.fromOffset(628,404),UDim2.fromOffset(-28,-20)
	drawing.Parent=map
	for i=-150,150,50 do
		local x,y=Plan.toBoard(i,i)
		rect(drawing,x,224,1,350,colors.INK)
		rect(drawing,342,y,525,1,colors.INK)
	end
	for _,area in ipairs(Plan.AREAS) do
		local x,y=Plan.toBoard(area.x,area.z)
		rect(drawing,x,y,area.w*1.50,area.d*1.05,colors[area.tone])
		rect(drawing,x,y,area.w*1.50-7,area.d*1.05-7,colors.PANEL)
	end
	for _,route in ipairs(Plan.ROUTES) do
		for i=2,#route do
			local a,b=route[i-1],route[i]
			line(drawing,{Plan.toBoard(a.x,a.z)},{Plan.toBoard(b.x,b.z)},colors.HALL,3)
		end
	end
	local gx,gy=Plan.toBoard(Gate.X,Gate.Z)
	local gateIcon=rect(drawing,gx,gy,16,9,colors.RELAY)
	local x,y=Plan.toBoard(Plan.MUSTER.x,Plan.MUSTER.z)
	rect(drawing,x,y,18,18,colors.EXIT,45)
	label(drawing,"VOUS / YOU",x+13,y-12,94,24,colors.EXIT,17)
	emblem(drawing,Plan.BEACON,"06",colors.EXIT,61,23)
	emblem(drawing,Plan.AID,"+",colors.AID,60,-4)
	emblem(drawing,Plan.ARMOR,"◆",colors.DOCK,-49,17)
	emblem(drawing,{x=0,z=Plan.KIT.z},"C",colors.RELAY,-72,-6)
	emblem(drawing,Plan.RELAYS[1],"A",colors.RELAY,-32,0)
	emblem(drawing,Plan.RELAYS[2],"B",colors.RELAY,29,0)
	label(drawing,"03",gx-12,204,27,25,colors.HALL,18)
	label(drawing,"04",152,210,35,25,colors.DOCK,18)
	label(drawing,"04",505,210,35,25,colors.DOCK,18)
	label(drawing,"N ▲",90,66,55,26,colors.WHITE,16)
	local rows={
		{"03  HALL DE TRI / SORTING HALL",colors.HALL},
		{"04  QUAIS HAUTS / UPPER DOCKS",colors.DOCK},
		{"A·B  RELAIS / RELAYS",colors.RELAY},
		{"C  CASIERS / RACKS",colors.RELAY},
		{"+  SOINS / AID      ◆  ARMURE / ARMOR",colors.AID},
		{"06  EXTRACTION / EXTRACTION",colors.EXIT},
	}
	for i,row in ipairs(rows) do
		local ny=79+(i-1)*45
		rect(g,878,ny+21,426,42,colors.PANEL)
		rect(g,667,ny+21,5,42,row[2])
		label(g,row[1],682,ny,411,42,row[2],19)
	end
	local gateText=label(g,"",675,354,421,45,colors.WHITE,18)
	label(g,"PLAN SIMPLIFIÉ / SCHEMATIC",30,479,550,28,colors.HALL,16)
	local function update()
		local state=Plan.gateState(workspace:GetAttribute("IYSurvivalGatePresent")==true,
			workspace:GetAttribute("IYSurvivalGateOpen")==true)
		gateIcon.BackgroundColor3=state=="OPEN" and colors.EXIT or colors.RELAY
		gateText.Text=state=="OPEN" and "RACCOURCI OUVERT / SHORTCUT OPEN"
			or state=="CLOSED" and "RACCOURCI : 2 RELAIS / SHORTCUT: 2 RELAYS"
			or "HALL PAR LES CÔTÉS / HALL VIA SIDE LANES"
	end
	local bindings={}
	mountByBoard[physicalSign]=function(mounted)
		if #mounted==0 or #bindings>0 then return end
		label(g,"DÉFENSES GRATUITES · 1 FOIS/VAGUE / FREE · 1/WAVE",674,404,420,24,colors.WHITE,15)
		for index,station in ipairs(mounted) do
			local offset=DEFENSE_OFFSETS[station.code] or {0,-23}
			local mx,my=Plan.toBoard(station.x,station.z)
			local px,py=mx+offset[1],my+offset[2]
			local tint=station.support and colors.AID or station.lure and colors.RELAY or colors.HALL
			line(drawing,{mx,my},{px,py},tint,2)
			local mark=rect(drawing,mx,my,station.support and 16 or 11,11,tint,(station.lure or station.support) and 0 or 45)
			rect(drawing,px,py,50,21,colors.INK)
			label(drawing,station.code,px-21,py-10,46,20,tint,15)
			local role=station.support and "ARMURE / ARMOR" or station.lure and "LEURRE / LURE" or "GIVRE / FROST"
			local y=427+(index-1)*21
			label(g,station.code.."   "..role,675,y,216,21,tint,16)
			local stateText=label(g,"",893,y,197,21,colors.WHITE,15)
			local function refresh()
				local state=station.assembly:GetAttribute("TZDefenseState")
				local seconds=station.assembly:GetAttribute("TZDefenseDuration")
				stateText.Text=state=="READY" and (seconds and ("PRÊT / READY · %ds"):format(seconds) or "PRÊT / READY")
					or state=="ACTIVE" and "ACTIF / ACTIVE"
					or state=="SPENT" and "RECHARGE / SPENT" or "HORS VAGUE / OFF"
				mark.BackgroundColor3=(state=="ACTIVE" or state=="READY") and tint or colors.FREIGHT
			end
			table.insert(bindings,station.assembly:GetAttributeChangedSignal("TZDefenseState"):Connect(refresh))
			if not station.support then
				table.insert(bindings,station.assembly:GetAttributeChangedSignal("TZDefenseDuration"):Connect(refresh))
			end
			refresh()
		end
	end
	local a=workspace:GetAttributeChangedSignal("IYSurvivalGatePresent"):Connect(update)
	local b=workspace:GetAttributeChangedSignal("IYSurvivalGateOpen"):Connect(update)
	physicalSign.Destroying:Connect(function()
		a:Disconnect()
		b:Disconnect()
		for _,binding in ipairs(bindings) do binding:Disconnect() end
		mountByBoard[physicalSign]=nil
	end)
	update()
end

function Art.defenses(physicalSign,mounted)
	local mount=physicalSign and mountByBoard[physicalSign]
	if mount then mount(mounted) end
end

function Art.forward(arena)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame="Muster / hall orientation",Vector3.new(12.6,1.35,.20),
		CFrame.lookAt(Vector3.new(0,5.75,116),Vector3.new(0,5.75,117))
	p.Color,p.Material=colors.INK,Enum.Material.Metal
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Parent=arena
	local g=gui(p,Enum.NormalId.Front,650,80,74)
	rect(g,13,40,12,65,colors.HALL)
	rect(g,637,40,12,65,colors.HALL)
	label(g,"03  HALL DE TRI  /  SORTING HALL",39,2,580,43,colors.WHITE,27)
	label(g,"ACCÈS LATÉRAUX  /  SIDE LANES",39,43,580,34,colors.HALL,21)
end
return Art
