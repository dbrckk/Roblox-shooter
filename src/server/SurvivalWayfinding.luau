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
