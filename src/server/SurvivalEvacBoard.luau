local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local View=require(Shared.SurvivalEvacView)
local Art={}
local STEEL=Color3.fromRGB(54,73,83)
local INK=Color3.fromRGB(22,32,40)
local WHITE=Color3.fromRGB(244,239,222)
local MUTED=Color3.fromRGB(151,177,188)
local AMBER=Color3.fromRGB(247,195,119)
local TEAL=Color3.fromRGB(134,235,202)

local function piece(group,name,origin,x,y,z,w,h,d,color)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Position=name,Vector3.new(w,h,d),origin+Vector3.new(x,y,z)
	p.Color,p.Material=color,Enum.Material.Metal
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p:SetAttribute("NeonArtTier","Core")
	p.Parent=group
	return p
end
local function rect(gui,x,y,w,h,color)
	local f=Instance.new("Frame")
	f.Position,f.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	f.BackgroundColor3,f.BorderSizePixel=color,0
	f.Parent=gui
	return f
end
local function label(gui,x,y,w,h,body,color,size)
	local l=Instance.new("TextLabel")
	l.Position,l.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	l.Text,l.TextColor3,l.TextSize=body,color,size
	l.TextWrapped,l.BackgroundTransparency,l.Font=true,1,Enum.Font.GothamBold
	l.Parent=gui
	return l
end

function Art.mount(pad,radius)
	local group=Instance.new("Folder")
	group.Name="E-01 / evacuation gantry"
	group.Parent=pad
	-- Behind the pad, not across the approach or inside the evacuation cylinder.
	local origin=Vector3.new(pad.Position.X,pad.Position.Y-pad.Size.X/2,pad.Position.Z+radius+4)
	for _,s in ipairs({-1,1}) do
		piece(group,"Gantry foot",origin,s*5.25,.18,0,1.22,.36,1.4,INK)
		piece(group,"Gantry post",origin,s*5.25,2.4,0,.40,4.52,.46,STEEL)
	end
	local board=piece(group,"Dispatch status board",origin,0,5.30,0,11.5,2.20,.36,INK)
	piece(group,"Gantry crown",origin,0,6.47,0,11.9,.15,.65,STEEL)
	piece(group,"Lower screen guard",origin,0,4.12,0,11.9,.15,.65,STEEL)
	local displays={}
	for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
		local gui=Instance.new("SurfaceGui")
		gui.Name,gui.Face,gui.CanvasSize="Evacuation status",face,Vector2.new(620,130)
		gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,.12,80
		gui.Parent=board
		rect(gui,14,12,95,106,STEEL)
		label(gui,16,24,91,80,"E-01",WHITE,29)
		label(gui,113,7,492,41,"ÉVACUATION / EXTRACTION",WHITE,29)
		local rule=rect(gui,139,52,440,3,MUTED)
		local detail=label(gui,118,61,482,62,"",MUTED,24)
		displays[#displays+1]={rule=rule,detail=detail}
	end
	local previous
	return function(state,present,total)
		local copy,tone=View.board(state,present,total)
		if copy==previous then return end
		previous=copy
		local tint=tone=="GO" and TEAL or tone=="WAIT" and AMBER or MUTED
		for _,display in ipairs(displays) do
			display.detail.Text,display.detail.TextColor3=copy,tint
			display.rule.BackgroundColor3=tint
		end
	end
end

return Art
