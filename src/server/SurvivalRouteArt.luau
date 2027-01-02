local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalMapRoutes)
local Art={}
local STEEL=Color3.fromRGB(28,38,43)
local WHITE=Color3.fromRGB(245,233,212)

local function piece(group,name,size,cf,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Parent=group
	return p
end
local function canvas(part,face,w,h,distance)
	local gui=Instance.new("SurfaceGui")
	gui.Name="DockRouteArt"
	gui.Face,gui.CanvasSize,gui.MaxDistance=face,Vector2.new(w,h),distance
	gui.LightInfluence,gui.AlwaysOnTop=.18,false
	gui.Parent=part
	return gui
end
local function rect(parent,x,y,w,h,color,angle)
	local f=Instance.new("Frame")
	f.AnchorPoint=Vector2.new(.5,.5)
	f.Position,f.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	f.BackgroundColor3,f.Rotation,f.BorderSizePixel=color,angle or 0,0
	f.Parent=parent
end
local function label(parent,text,x,y,w,h,color,font)
	local l=Instance.new("TextLabel")
	l.Position,l.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
	l.Text,l.TextColor3,l.TextScaled=text,color,true
	l.Font,l.BackgroundTransparency,l.TextXAlignment=font,1,Enum.TextXAlignment.Left
	l.Parent=parent
end
local function clear(mark,ray,length)
	local center=Vector3.new(mark.x,0,mark.z)
	local dir=Vector3.new(mark.dx,0,mark.dz)
	local right=Vector3.new(-mark.dz,0,mark.dx)
	-- All four corners stay on the original yard surface, never on a prop or a ramp.
	for _,x in ipairs({-1,1}) do
		for _,z in ipairs({-1,1}) do
			local sample=center+right*x*1.65+dir*z*1.7
			local hit=workspace:Raycast(sample+Vector3.new(0,3,0),Vector3.new(0,-3.3,0),ray)
			if not hit or hit.Instance.Name~="TERMINAL / floor" or math.abs(hit.Position.Y)>.03
				or hit.Normal.Y<.99 then return false end
		end
	end
	-- A mark only promises its next short segment. It never certifies the whole route.
	for _,offset in ipairs({-1.6,0,1.6}) do
		if workspace:Raycast(center+right*offset+Vector3.new(0,2.1,0),dir*length,ray) then return false end
	end
	return true
end
local function ground(group,mark,color,style)
	local center=Vector3.new(mark.x,.037,mark.z)
	local direction=Vector3.new(mark.dx,0,mark.dz)
	local stamp=piece(group,"Lane stencil "..style.code,Vector3.new(3.2,.018,3.3),
		CFrame.lookAt(center,center+direction),STEEL,Enum.Material.SmoothPlastic)
	local gui=canvas(stamp,Enum.NormalId.Top,128,128,68)
	-- World-space chevrons: a Top SurfaceGui cannot invert the direction of the arrow.
	local tip=stamp.CFrame:PointToWorldSpace(Vector3.new(0,.019,-.95))
	for _,side in ipairs({-1,1}) do
		local tail=stamp.CFrame:PointToWorldSpace(Vector3.new(side*.98,.019,.18))
		piece(group,"Lane chevron "..style.code,Vector3.new(.23,.017,(tip-tail).Magnitude),
			CFrame.lookAt((tip+tail)*.5,tip),color,Enum.Material.SmoothPlastic)
	end
	-- Stripe count is a second cue besides color, and is readable from either side.
	for i=1,style.notches do rect(gui,64+(i-(style.notches+1)/2)*15,103,7,10,WHITE) end
end
local function guide(group,mark,color,style,ray)
	local direction=Vector3.new(mark.dx,0,mark.dz)
	local pos=Vector3.new(mark.x,0,mark.z)+Vector3.new(-mark.dz,0,mark.dx)*3.25
	local foot=workspace:Raycast(pos+Vector3.new(0,6,0),Vector3.new(0,-6.3,0),ray)
	if not foot or foot.Instance.Name~="TERMINAL / floor" or math.abs(foot.Position.Y)>.03 then return false end
	piece(group,"Route post "..style.code,Vector3.new(.23,4.7,.26),CFrame.new(pos+Vector3.new(0,2.35,0)),STEEL,Enum.Material.Metal)
	local center=pos+Vector3.new(0,4.45,0)
	-- Front faces the approach. Back names the sector but never shows a reversed arrow.
	local panel=piece(group,"Route board "..style.code,Vector3.new(7.7,2.06,.22),
		CFrame.lookAt(center,center-direction),STEEL,Enum.Material.Metal)
	for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
		local gui=canvas(panel,face,420,112,88)
		rect(gui,7,56,14,112,color)
		label(gui,style.code,24,12,70,88,color,Enum.Font.GothamBold)
		local suffix=mark.suffix or ""
		label(gui,style.fr..suffix,100,12,295,47,WHITE,Enum.Font.GothamBold)
		label(gui,style.en..suffix,100,59,295,35,color,Enum.Font.GothamMedium)
	end
	return true
end

function Art.build(arena)
	local group=Instance.new("Folder")
	group.Name="TERMINAL ZÉRO / lane navigation"
	group.Parent=arena
	local ray=RaycastParams.new()
	ray.FilterType,ray.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	ray.RespectCanCollide,ray.IgnoreWater=true,true
	local stamps,guides=0,0
	for _,mark in ipairs(Plan.markers()) do
		if stamps>=Plan.MAX_MARKS then break end
		if not Plan.safeShape(mark) or not clear(mark,ray,mark.kind=="EXIT" and 3.2 or 5.5) then continue end
		local style=Plan.TYPES[mark.kind]
		local color=Color3.fromRGB(table.unpack(style.rgb))
		ground(group,mark,color,style)
		stamps+=1
		if mark.guide and guides<Plan.MAX_GUIDES and guide(group,mark,color,style,ray) then guides+=1 end
	end
	group:SetAttribute("TZLaneStamps",stamps)
	group:SetAttribute("TZLaneGuides",guides)
end
return Art
