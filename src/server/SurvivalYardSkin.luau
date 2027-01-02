-- Optional calibrated art. Both parts mount together, and physical walls stay authoritative.
local ServerStorage=game:GetService("ServerStorage")
local Skin={}
local FRAMES={FRAME=Vector3.new(14.72,9.98,15.395),INSET=Vector3.new(11.03,8.43,14.56)}
local CENTERS={FRAME=4.99,INSET=4.32}

local function source(root,tag,kind)
	local entry=root and root:FindFirstChild(tag.."_"..kind)
	local item=entry and entry:FindFirstChild("MESH")
	if not entry or entry:GetAttribute("TZArtVersion")~=1 or not item or not item:IsA("MeshPart")
		or item.MeshId=="" or not item.Archivable then return nil end
	if (item.Size-FRAMES[kind]).Magnitude>.38
		or math.abs(item.CFrame.X)>.18 or math.abs(item.CFrame.Z)>.18
		or math.abs(item.CFrame.Y-CENTERS[kind])>.35
		or item.CFrame.UpVector.Y<.995 or math.abs(item.CFrame.RightVector.X)<.995 then return nil end
	for _,child in ipairs(item:GetDescendants()) do
		if not child:IsA("SurfaceAppearance") then return nil end
	end
	return item
end

function Skin.mount(model,zone,anchor)
	local tag=zone.code=="02-W" and "CROSSING_WEST" or zone.code=="05-E" and "CROSSING_EAST"
	if not tag then return false end
	local registry=ServerStorage:FindFirstChild("TZ_VisualArt")
	local frame,inset=source(registry,tag,"FRAME"),source(registry,tag,"INSET")
	if not frame or not inset then return false end
	local f,i=frame:Clone(),inset:Clone()
	if not (f and i) then
		if f then f:Destroy() end
		if i then i:Destroy() end
		return false
	end
	for _,part in ipairs({f,i}) do
		part.CFrame,part.Transparency=anchor*part.CFrame,0
		part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
		part.Parent=model
	end
	return true
end
return Skin
