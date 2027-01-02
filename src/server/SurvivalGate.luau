local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.SurvivalGatePlan)
local Art = require(script.Parent.SurvivalWayfinding)
local Structure = require(script.Parent.SurvivalStructureArt)
local WorldPbr = require(script.Parent.WorldPbrMaterials)
local Gate = {}
local shutter, signal, setPlate, setShutterArt
local relayMask, indicators = 0,{}
local open,wanted,polling = false,false,false
local AMBER = Color3.fromRGB(246,164,72)
local CYAN = Color3.fromRGB(100,233,206)
local UNPOWERED = Color3.fromRGB(76,88,91)
local CIRCUITS = {Color3.fromRGB(225,167,111),Color3.fromRGB(130,192,232)}

local function piece(parent,name,size,pos,material,color,solid)
	local p = Instance.new("Part")
	p.Name,p.Size,p.Position = name,size,pos
	p.Material,p.Color = material,color
	p.Anchored,p.CanTouch = true,false
	p.CanCollide,p.CanQuery,p.CastShadow = solid,solid,solid
	p.Parent = parent
	return p
end

local function refreshDisplay()
	local steadyOpen=open and wanted
	signal.Color=steadyOpen and CYAN or AMBER
	setPlate(Layout.status(relayMask,open,wanted))
	for _,entry in ipairs(indicators) do
		local lit=relayMask==entry.circuit or relayMask==3
		entry.part.Color=lit and CIRCUITS[entry.circuit] or UNPOWERED
	end
end

local function setOpen(value)
	if not shutter or open==value then return false end
	if value then
		shutter.CanCollide,shutter.CanQuery = false,false
	else
		shutter.CanQuery,shutter.CanCollide = true,true
	end
	shutter.Transparency,shutter.CastShadow = (setShutterArt or value) and 1 or 0,not (setShutterArt or value)
	if setShutterArt then setShutterArt(value) end
	open = value
	refreshDisplay()
	workspace:SetAttribute("IYSurvivalGateOpen",value)
	return true
end

local function isOccupied()
	for _, player in ipairs(Players:GetPlayers()) do
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			if Layout.inClosingZone(p.X-Layout.X,p.Y,p.Z-Layout.Z) then return true end
		end
	end
	return false
end

function Gate.setPowered(value,mask)
	wanted,relayMask = value,mask or 0
	if not shutter then return false end
	local changed = setOpen(Layout.nextOpen(value,open,not value and open and isOccupied()))
	if not changed then refreshDisplay() end
	if not wanted and open and not polling then
		polling = true
		task.spawn(function()
			while not wanted and open do
				task.wait(.25)
				if not wanted and not isOccupied() then setOpen(false) end
			end
			polling = false
		end)
	end
	return changed
end

function Gate.build(arena)
	local wall = arena:FindFirstChild("WAREHOUSE / north bulkhead")
	if not wall or not wall:IsA("BasePart") or wall.Size~=Vector3.new(Layout.WALL_WIDTH,Layout.WALL_HEIGHT,Layout.THICKNESS)
		or wall.Position~=Vector3.new(Layout.X,Layout.WALL_HEIGHT/2,Layout.Z) or wall.Orientation~=Vector3.zero then
		warn("[TERMINAL ZÉRO] Bulkhead changed; leaving the original route intact")
		return
	end
	open,wanted,setShutterArt,relayMask,indicators = false,false,nil,0,{}
	local geometry = Instance.new("Folder")
	geometry.Name = "Survival powered warehouse passage"
	geometry.Parent = arena
	local bulkhead={}
	for index, section in ipairs(Layout.sections()) do
		local p = piece(geometry,"Bulkhead "..index,Vector3.new(section.w,section.h,Layout.THICKNESS),
			Vector3.new(Layout.X+section.x,section.y,Layout.Z),wall.Material,wall.Color,true)
		p:SetAttribute("WallRunnable",true)
		table.insert(bulkhead,p)
	end
	shutter = piece(geometry,"Powered shutter",Vector3.new(Layout.WIDTH,Layout.HEIGHT,Layout.THICKNESS),
		Vector3.new(Layout.X,Layout.HEIGHT/2,Layout.Z),Enum.Material.Metal,Color3.fromRGB(74,83,85),true)
	WorldPbr.apply(shutter,"warehouse_steel")
	setShutterArt=Structure.gate(geometry,CFrame.new(Layout.X,0,Layout.Z))
	geometry:SetAttribute("TZVisualState",setShutterArt and "MOUNTED" or "NATIVE_FALLBACK")
	if setShutterArt then
		for _,p in ipairs(bulkhead) do p.Transparency,p.CastShadow=1,false end
		shutter.Transparency,shutter.CastShadow=1,false
	end
	for _,mark in ipairs(Layout.markers(setShutterArt~=nil)) do
		local strip=piece(geometry,"Circuit indicator "..mark.circuit,Vector3.new(.23,Layout.HEIGHT-.75,.16),
			Vector3.new(Layout.X+mark.x,Layout.HEIGHT/2,Layout.Z+mark.z),
			Enum.Material.SmoothPlastic,UNPOWERED,false)
		indicators[#indicators+1]={part=strip,circuit=mark.circuit}
	end
	signal = piece(geometry,"Power bar",Vector3.new(Layout.WIDTH,.25,Layout.THICKNESS+(setShutterArt and 1.68 or .3)),
		Vector3.new(Layout.X,Layout.HEIGHT+.22,Layout.Z),Enum.Material.Neon,AMBER,false)
	local plate = piece(geometry,"Powered passage sign",Vector3.new(Layout.WIDTH,2.4,Layout.THICKNESS+(setShutterArt and 1.68 or .28)),
		Vector3.new(Layout.X,Layout.HEIGHT+1.75,Layout.Z),Enum.Material.Metal,Color3.fromRGB(34,44,47),false)
	setPlate = Art.plate(plate,"N-01","PASSAGE NORD / NORTH GATE","2 RELAIS REQUIS / 2 RELAYS",CYAN)
	refreshDisplay()
	wall:Destroy()
	workspace:SetAttribute("IYSurvivalGateOpen",false)
	workspace:SetAttribute("IYSurvivalGatePresent",true)
end

return Gate
