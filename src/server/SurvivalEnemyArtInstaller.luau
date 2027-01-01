-- Called explicitly from the command bar in an editable local Studio session.
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.SurvivalEnemyArtPlan)
local Installer = {}

local function unique(root,name)
	local found
	for _, node in ipairs(root:GetDescendants()) do
		if (node.Name==name or node.Name==name.."_MESH") and (node:IsA("MeshPart") or node:IsA("Model")) then
			if not found or found:IsDescendantOf(node) then
				found=node
			elseif not node:IsDescendantOf(found) then
				return nil
			end
		end
	end
	return found
end

local function center(node)
	if not node then return nil end
	if node:IsA("MeshPart") then return node.Position end
	return (node:GetBoundingBox()).Position
end

local function getPieces(group)
	if group:IsA("MeshPart") then return {group} end
	local result={}
	for _, item in ipairs(group:GetDescendants()) do
		if item:IsA("MeshPart") then table.insert(result,item) end
	end
	return result
end

function Installer.install(root,kind)
	if not RunService:IsStudio() or RunService:IsRunning() then return false,"Studio edit mode only" end
	if typeof(root)~="Instance" or not root:IsA("Model") or not root:IsDescendantOf(workspace)
		or not Plan.KINDS[kind] then return false,"Select the imported model and pass a valid kind" end
	local o=center(unique(root,"TZ_CAL_O"))
	local x=center(unique(root,"TZ_CAL_X"))
	local y=center(unique(root,"TZ_CAL_Y"))
	local z=center(unique(root,"TZ_CAL_Z"))
	if not (o and x and y and z) then return false,"Four uniquely named calibration markers required" end
	x,y,z=x-o,y-o,z-o
	local ux,uy,uz=x.Unit,y.Unit,z.Unit
	local scale=Plan.calibrationScale(x.Magnitude,y.Magnitude,z.Magnitude,
		ux:Dot(uy),ux:Dot(uz),uy:Dot(uz),ux:Cross(uy):Dot(uz))
	if not scale then return false,"Calibration axes are mirrored, skewed or scaled unevenly" end

	local basis=CFrame.fromMatrix(o,ux,uy,uz)
	local turn=CFrame.Angles(0,math.pi,0)
	local pending=Instance.new("Folder")
	pending.Name=kind
	local partCount=0
	local used={}
	local function decline(reason)
		pending:Destroy()
		return false,reason
	end
	for _, row in ipairs(Plan.PARTS) do
		local suffix,limb,px,py=table.unpack(row)
		local group=unique(root,"TZ_"..kind.."_"..suffix)
		if not group then return decline("Missing or repeated source group: "..suffix) end
		local meshes=getPieces(group)
		if #meshes<1 or #meshes>7 then return decline("Unexpected mesh count in "..suffix) end
		partCount+=#meshes
		local bucket=Instance.new("Folder")
		bucket.Name,bucket.Parent=limb,pending
		for i, source in ipairs(meshes) do
			if used[source] or source.MeshId=="" then return decline("Invalid or repeated mesh in "..suffix) end
			used[source]=true
			local size=source.Size/scale
			local cf=basis:ToObjectSpace(source.CFrame)
			local d=cf.Position/scale-Vector3.new(px,py,0)
			if not Plan.validPiece(size.X,size.Y,size.Z,d.X,d.Y,d.Z) then
				return decline("Sizing or position outside the rig budget: "..suffix)
			end
			local skin=source:Clone()
			if not skin then return decline("Source mesh is not cloneable: "..suffix) end
			for _, child in ipairs(skin:GetChildren()) do
				if not child:IsA("SurfaceAppearance") then child:Destroy() end
			end
			skin.Name="Skin"..i
			skin.Size=size
			skin.CFrame=CFrame.identity
			skin.PivotOffset=CFrame.identity
			skin.Anchored,skin.CanCollide,skin.CanTouch,skin.CanQuery,skin.Massless=true,false,false,false,true
			skin:SetAttribute("TZLimbOffset",turn*(CFrame.new(d)*cf.Rotation))
			skin.Parent=bucket
		end
	end
	if partCount>(kind=="BREAKER" and 36 or 6) then return decline("Mesh count exceeds profile budget") end
	pending:SetAttribute("TZArtVersion",Plan.VERSION)
	local registry=ServerStorage:FindFirstChild("TZ_EnemyArt")
	if registry and not registry:IsA("Folder") then return decline("TZ_EnemyArt must be a Folder") end
	if not registry then
		registry=Instance.new("Folder")
		registry.Name,registry.Parent="TZ_EnemyArt",ServerStorage
	end
	local previous=registry:FindFirstChild(kind)
	if previous then previous:Destroy() end
	pending.Parent=registry
	return true,("Local template prepared: %s (%d meshes)"):format(kind,partCount)
end
return Installer
