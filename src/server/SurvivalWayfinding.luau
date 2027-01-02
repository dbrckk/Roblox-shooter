-- Original dock signage. Passive geometry: no collisions, queries, shadows or animation.
local ObjectiveArt = require(script.Parent.SurvivalObjectiveArt)
local Art = {}
local INK = Color3.fromRGB(18,26,29)
local CREAM = Color3.fromRGB(247,237,211)

local function piece(parent,name,size,cf,color,material)
	local p = Instance.new("Part")
	p.Name,p.Size,p.CFrame = name,size,cf
	p.Color,p.Material = color,material
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow = true,false,false,false,false
	p.Parent = parent
	return p
end

local function label(parent,text,color,height,y,fontSize,font)
	local item = Instance.new("TextLabel")
	item.Size,item.Position = UDim2.new(1,-16,height,0),UDim2.new(0,8,y,0)
	item.BackgroundTransparency,item.TextColor3,item.Text = 1,color,text
	item.Font,item.TextSize,item.TextScaled = font,fontSize,true
	item.Parent = parent
	local clamp = Instance.new("UITextSizeConstraint")
	clamp.MinTextSize,clamp.MaxTextSize = 9,fontSize
	clamp.Parent = item
	return item
end

function Art.plate(station,code,title,detail,accent)
	local lines = {}
	for _, face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
		local gui = Instance.new("SurfaceGui")
		gui.Name,gui.Face,gui.CanvasSize = "DockPlate",face,Vector2.new(300,152)
		gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance = false,.1,65
		gui.Parent = station
		local panel = Instance.new("Frame")
		panel.Position,panel.Size = UDim2.fromScale(.06,.12),UDim2.fromScale(.88,.76)
		panel.BackgroundColor3,panel.BorderSizePixel = INK,0
		panel.Parent = gui
		label(panel,code,accent,.24,.05,30,Enum.Font.GothamBold)
		label(panel,title,CREAM,.34,.30,36,Enum.Font.GothamBold)
		table.insert(lines,label(panel,detail,CREAM,.23,.69,25,Enum.Font.GothamMedium))
	end
	return function(text)
		for _, line in ipairs(lines) do line.Text = text end
	end
end

function Art.stationPlate(station,code,title,detail,accent)
	-- Separate it from the new cabinet, whose face can occlude the old labels.
	local plateHeight=1.24
	local pole = piece(station,"Service sign bracket",Vector3.new(.23,.31,.26),
		station.CFrame*CFrame.new(0,station.Size.Y/2+.11,0),INK,Enum.Material.Metal)
	local mount = piece(station,"Service price sign",Vector3.new(4.05,plateHeight,.20),
		pole.CFrame*CFrame.new(0,plateHeight/2+.10,0),INK,Enum.Material.Metal)
	return Art.plate(mount,code,title,detail,accent)
end

function Art.rack(station,design,code,title,detail)
	local accent=Color3.fromRGB(table.unpack(design.color))
	local cf=station.CFrame
	local steel=Color3.fromRGB(71,82,86)
	local lit=Enum.Material.Neon
	local metal=Enum.Material.Metal
	-- All pieces stay inside the station footprint; only the sign rises above it.
	piece(station,"Rack footing",Vector3.new(4.44,.28,1.96),cf*CFrame.new(0,-1.36,0),INK,metal)
	piece(station,"Rack chassis",Vector3.new(4.28,2.38,1.48),cf*CFrame.new(0,-.17,0),steel,metal)
	piece(station,"Rack lintel",Vector3.new(4.42,.25,1.84),cf*CFrame.new(0,1.09,0),INK,metal)
	piece(station,"Rack floor strip",Vector3.new(4.1,.07,1.99),cf*CFrame.new(0,-1.19,0),accent,lit)
	for _, side in ipairs({-1,1}) do
		piece(station,"Rack upright",Vector3.new(.23,2.62,1.88),cf*CFrame.new(side*2.02,-.08,0),INK,metal)
		piece(station,"Rack color stripe",Vector3.new(.10,1.47,1.93),cf*CFrame.new(side*1.76,.05,0),accent,lit)
	end
	piece(station,"Rack sign post",Vector3.new(.70,.40,.48),cf*CFrame.new(0,1.35,0),steel,metal)
	local sign=piece(station,"Rack identity sign",Vector3.new(4.40,1.46,.24),
		cf*CFrame.new(0,2.24,0),INK,metal)
	for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
		local gui=Instance.new("SurfaceGui")
		gui.Name,gui.Face,gui.CanvasSize="EquipmentPlate",face,Vector2.new(360,120)
		gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,.1,65
		gui.Parent=sign
		local panel=Instance.new("Frame")
		panel.Size,panel.BackgroundColor3,panel.BorderSizePixel=UDim2.fromScale(1,1),INK,0
		panel.Parent=gui
		local badge=Instance.new("Frame")
		badge.Position,badge.Size=UDim2.fromOffset(13,16),UDim2.fromOffset(88,88)
		badge.BackgroundColor3,badge.BorderSizePixel=Color3.fromRGB(36,48,53),0
		badge.Parent=panel
		for _,mark in ipairs(design.marks) do
			local bar=Instance.new("Frame")
			bar.AnchorPoint=Vector2.new(.5,.5)
			bar.Position=UDim2.fromScale(mark[1]/64,mark[2]/64)
			bar.Size=UDim2.fromScale(mark[3]/64,mark[4]/64)
			bar.Rotation,bar.BorderSizePixel=mark[5],0
			bar.BackgroundColor3=(mark[6]==true) and INK or accent
			bar.Parent=badge
		end
		local copy=Instance.new("Frame")
		copy.Position,copy.Size=UDim2.fromOffset(108,0),UDim2.new(1,-115,1,0)
		copy.BackgroundTransparency=1
		copy.Parent=panel
		label(copy,code,accent,.20,.06,21,Enum.Font.GothamBold)
		label(copy,title,CREAM,.38,.28,39,Enum.Font.GothamBold)
		label(copy,detail,CREAM,.24,.70,25,Enum.Font.GothamMedium)
	end
end

function Art.extraction(pad,radius)
	local folder = Instance.new("Folder")
	folder.Name = "Extraction markers"
	folder.Parent = pad
	local bases,lenses,models = {},{},{}
	local p = pad.Position
	for _, offset in ipairs({Vector3.new(1,0,0),Vector3.new(-1,0,0),Vector3.new(0,0,1),Vector3.new(0,0,-1)}) do
		local foot = p+offset*(radius+.45)
		local mount=ObjectiveArt.mount("MARKER",folder,CFrame.lookAt(foot,foot+offset))
		if mount then
			table.insert(models,mount)
		else
			table.insert(bases,piece(folder,"Beacon housing",Vector3.new(.45,1.9,.45),
				CFrame.new(foot+Vector3.new(0,.95,0)),INK,Enum.Material.Metal))
			table.insert(lenses,piece(folder,"Beacon lens",Vector3.new(.52,.38,.52),
				CFrame.new(foot+Vector3.new(0,2.1,0)),CREAM,Enum.Material.Neon))
		end
	end
	folder:SetAttribute("TZVisualState",#models==4 and "MOUNTED" or "NATIVE_FALLBACK")
	local state
	return function(nextState)
		if nextState == state then return end
		state = nextState
		for _, apply in ipairs(models) do apply(state) end
		local visible = state ~= "OFF"
		local color = state == "HOLD" and Color3.fromRGB(199,255,234)
			or state == "ARMED" and Color3.fromRGB(88,228,199)
			or Color3.fromRGB(255,195,103)
		for i, lens in ipairs(lenses) do
			bases[i].Transparency = visible and 0 or 1
			lens.Transparency = visible and 0 or 1
			lens.Color = color
		end
	end
end

return Art
