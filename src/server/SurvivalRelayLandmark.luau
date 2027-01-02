-- Readable from every approach; no physical obstruction or interaction of its own.
local Art={}
local STEEL=Color3.fromRGB(54,73,83)
local INK=Color3.fromRGB(20,30,39)
local WHITE=Color3.fromRGB(245,239,222)
local IDENTITY={Color3.fromRGB(225,167,111),Color3.fromRGB(130,192,232)}
local ACTIVE=Color3.fromRGB(141,232,189)
local STANDBY=Color3.fromRGB(225,192,143)
local FACES={Enum.NormalId.Front,Enum.NormalId.Back,Enum.NormalId.Left,Enum.NormalId.Right}

local function piece(group,origin,name,x,y,z,w,h,d,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Position=name,Vector3.new(w,h,d),origin+Vector3.new(x,y,z)
	p.Color,p.Material=color,material
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p:SetAttribute("NeonArtTier","Core")
	p.Parent=group
	return p
end
local function rect(gui,x,y,w,h,color)
	local frame=Instance.new("Frame")
	frame.Position,frame.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	frame.BackgroundColor3,frame.BorderSizePixel=color,0
	frame.Parent=gui
end
local function label(gui,x,y,w,h,copy,color,size)
	local line=Instance.new("TextLabel")
	line.Position,line.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	line.Text,line.TextColor3,line.TextSize=copy,color,size
	line.BackgroundTransparency,line.Font=1,Enum.Font.GothamBold
	line.Parent=gui
	return line
end

function Art.mount(relay,index)
	local identity=IDENTITY[index]
	if not identity then return nil end
	local code=index==1 and "A" or "B"
	-- Derive the mast origin from the same authoritative part as the prompt.
	local origin=relay.Position-Vector3.new(0,relay.Size.Y/2,0)
	local group=Instance.new("Folder")
	group.Name="Relay "..code.." / landmark"
	group.Parent=relay
	for _,side in ipairs({-1,1}) do
		piece(group,origin,"Bridge upright",side*.5,5.13,.37,.22,2.52,.23,STEEL,Enum.Material.Metal)
	end
	piece(group,origin,"Socket bridge",0,4.14,.37,1.66,.25,.49,INK,Enum.Material.Metal)
	local badge=piece(group,origin,"Four-sided relay crown",0,7.23,0,2.86,1.83,2.86,INK,Enum.Material.Metal)
	piece(group,origin,"Enameled lower trim",0,6.27,0,3.01,.14,3.01,identity,Enum.Material.Metal)
	piece(group,origin,"Rain canopy",0,8.20,0,3.14,.24,3.14,STEEL,Enum.Material.Metal)
	piece(group,origin,"Roof circuit color",0,8.35,0,2.63,.085,2.63,identity,Enum.Material.Metal)
	local plates={}
	for _,face in ipairs(FACES) do
		local gui=Instance.new("SurfaceGui")
		gui.Name,gui.Face,gui.CanvasSize="Relay identity",face,Vector2.new(320,205)
		gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,.1,95
		gui.Parent=badge
		rect(gui,9,13,96,180,STEEL)
		label(gui,11,13,92,139,code,WHITE,93)
		for bar=1,index do
			rect(gui,28+(bar-1)*33,160,24,12,identity)
		end
		label(gui,116,29,193,38,"RELAIS / RELAY",WHITE,22)
		rect(gui,130,77,165,3,identity)
		plates[#plates+1]=label(gui,113,96,202,72,"",STANDBY,24)
	end
	local previous
	local function setPowered(powered)
		if previous==powered then return end
		previous=powered
		for _,plate in ipairs(plates) do
			plate.Text=powered and "ACTIF / ONLINE" or "À RÉTABLIR / OFF"
			plate.TextColor3=powered and ACTIVE or STANDBY
		end
	end
	setPowered(false)
	return setPowered
end

return Art
