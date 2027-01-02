local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalYardPassages)
local WorldPbr=require(script.Parent.WorldPbrMaterials)
local Skin=require(script.Parent.SurvivalYardSkin)
local Art={}
local STEEL=Color3.fromRGB(54,73,80)
local INK=Color3.fromRGB(24,36,41)
local PAPER=Color3.fromRGB(246,239,216)

local function piece(group,name,size,pos,color,solid,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Position,p.Color,p.Material=name,size,pos,color,material
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,solid,solid,false,solid
	p:SetAttribute("NeonArtTier","Core")
	p.Parent=group
	return p
end
local function label(gui,text,x,y,w,h,color,size)
	local line=Instance.new("TextLabel")
	line.Position,line.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	line.Text,line.TextColor3,line.TextSize=text,color,size
	line.BackgroundTransparency,line.TextXAlignment,line.Font=1,Enum.TextXAlignment.Left,Enum.Font.GothamBold
	line.Parent=gui
end
local function sign(part,side,zone,color)
	local gui=Instance.new("SurfaceGui")
	gui.Name="YardPassageIdentity"
	gui.Face=side<0 and Enum.NormalId.Front or Enum.NormalId.Back
	gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,.16,73
	gui.CanvasSize=Vector2.new(510,82)
	gui.Parent=part
	label(gui,zone.code,18,6,108,66,color,32)
	label(gui,zone.title,140,1,351,43,PAPER,25)
	label(gui,zone.en,140,45,351,34,color,19)
end

local function buildPassage(group,p,zone)
	local model=Instance.new("Folder")
	model.Name="Yard passage "..zone.code
	model:SetAttribute("TZCrossingX",p.x)
	model:SetAttribute("TZCrossingZ",p.z)
	model.Parent=group
	local tint=Color3.fromRGB(table.unpack(zone.rgb))
	local native={}
	for _,b in ipairs(Plan.blocks()) do
		local beam=piece(model,zone.code.." "..b.label,Vector3.new(b.w,b.h,b.d),
			Vector3.new(p.x+b.x,b.y,p.z),STEEL,true,Enum.Material.Metal)
		WorldPbr.apply(beam,"freight_steel")
		table.insert(native,beam)
	end
	for _,s in ipairs({-1,1}) do
		local endZ=p.z+s*(Plan.DEPTH/2+.13)
		local board=piece(model,"Crossing sign "..s,Vector3.new(9.8,1.3,.16),
			Vector3.new(p.x,Plan.HEIGHT-.75,endZ),INK,false,Enum.Material.Metal)
		sign(board,s,zone,tint)
		for _,x in ipairs({-1,1}) do
			piece(model,"Threshold post "..x..":"..s,Vector3.new(.23,7.3,.10),
				Vector3.new(p.x+x*(Plan.CLEAR_WIDTH/2+.26),3.70,endZ),tint,false,Enum.Material.Metal)
			for i=0,2 do
				piece(model,"Flank guide "..x..":"..s..":"..i,Vector3.new(.23,.021,1.1),
					Vector3.new(p.x+x*(Plan.WIDTH/2+2),.037,p.z+s*(3+i*3)),tint,false,Enum.Material.SmoothPlastic)
			end
		end
	end
	-- Two low-profile inlays trace the actual opening without altering the floor.
	for _,x in ipairs({-1,1}) do
		piece(model,"Passage inlay "..x,Vector3.new(.15,.021,Plan.DEPTH+3),
			Vector3.new(p.x+x*(Plan.CLEAR_WIDTH/2-.55),.038,p.z),tint,false,Enum.Material.SmoothPlastic)
	end
	local mounted=Skin.mount(model,zone,CFrame.new(p.x,0,p.z))
	model:SetAttribute("TZVisualState",mounted and "MOUNTED" or "NATIVE_FALLBACK")
	if mounted then
		for _,body in ipairs(native) do body.Transparency=1 end
	end
	return model
end

function Art.build(arena)
	local group=Instance.new("Folder")
	group.Name="TERMINAL ZÉRO / yard crossings"
	group.Parent=arena
	local overlaps=OverlapParams.new()
	overlaps.FilterType,overlaps.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	overlaps.RespectCanCollide,overlaps.MaxParts=true,1
	local ray=RaycastParams.new()
	ray.FilterType,ray.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	ray.RespectCanCollide,ray.IgnoreWater=true,true
	local function clear(a)
		-- Reserved rectangle guarantees a way around each side before any collider is created.
		if #workspace:GetPartBoundsInBox(CFrame.new(a.x,(Plan.HEIGHT+.22)/2,a.z),
			Vector3.new(a.w,Plan.HEIGHT-.10,a.d),overlaps)>0 then return false end
		for _,x in ipairs({-a.w/2+.4,0,a.w/2-.4}) do
			for _,z in ipairs({-a.d/2+.4,0,a.d/2-.4}) do
				local result=workspace:Raycast(Vector3.new(a.x+x,1.3,a.z+z),Vector3.new(0,-1.7,0),ray)
				if not result or result.Instance.Name~="TERMINAL / floor" or math.abs(result.Position.Y)>.03
					or result.Normal.Y<.99 then return false end
			end
		end
		return true
	end
	local built=0
	for _,zone in ipairs(Plan.ZONES) do
		local spot=Plan.select(zone,clear)
		if spot then
			buildPassage(group,spot,zone)
			built+=1
		end
	end
	group:SetAttribute("TZPhysicalCrossings",built)
end
return Art
