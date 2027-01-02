local ServerStorage=game:GetService("ServerStorage")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalObjectivePlan)
local Art={}

local function valid(kind,item,role)
	if not item or not item:IsA("MeshPart") or item.MeshId=="" or not item.Archivable then return false end
	local c,s=item.CFrame,item.Size
	if c.UpVector:Dot(Vector3.yAxis)<.995 or math.abs(c.RightVector:Dot(Vector3.xAxis))<.995
		or not Plan.validPiece(kind,role,s.X,s.Y,s.Z,c.X,c.Y,c.Z) then return false end
	for _, child in ipairs(item:GetDescendants()) do
		if role~="BODY" or not child:IsA("SurfaceAppearance") then return false end
	end
	return true
end

function Art.mount(kind,parent,anchor)
	local root=ServerStorage:FindFirstChild("TZ_ObjectiveArt")
	local entry=root and root:FindFirstChild(kind)
	if not entry or not entry:IsA("Folder") or entry:GetAttribute("TZArtVersion")~=Plan.VERSION then return nil end
	local body,lens=entry:FindFirstChild("BODY"),entry:FindFirstChild("LENS")
	if not valid(kind,body,"BODY") or not valid(kind,lens,"LENS") then return nil end
	local b,l=body:Clone(),lens:Clone()
	if not (b and l) then
		if b then b:Destroy() end
		if l then l:Destroy() end
		return nil
	end
	local folder=Instance.new("Folder")
	folder.Name="TZ_"..kind.."_Mounted"
	for _, part in ipairs({b,l}) do
		part.CFrame=anchor*part.CFrame
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		part.Transparency=1
		part.Parent=folder
	end
	l.TextureID=""; l.Material=Enum.Material.Neon
	folder.Parent=parent
	local current
	return function(state)
		if current==state then return end
		current=state
		local visible,r,g,bv=Plan.appearance(state)
		b.Transparency,l.Transparency=visible and 0 or 1,visible and 0 or 1
		l.Color=Color3.fromRGB(r,g,bv)
	end
end

return Art
