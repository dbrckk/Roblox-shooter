local RunService=game:GetService("RunService")
local ServerStorage=game:GetService("ServerStorage")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalObjectivePlan)
local Calibration=require(script.Parent.SurvivalStudioCalibration)
local Installer={}

function Installer.install(root,kind)
	if not RunService:IsStudio() or RunService:IsRunning() then return false,"Studio edit mode only" end
	if typeof(root)~="Instance" or not root:IsA("Model") or not root:IsDescendantOf(workspace)
		or not Plan.PROFILES[kind] then return false,"Select a calibrated objective model and pass its kind" end
	local basis,scale=Calibration.read(root)
	if not basis then return false,scale end
	local registry=ServerStorage:FindFirstChild("TZ_ObjectiveArt")
	if registry and not registry:IsA("Folder") then return false,"TZ_ObjectiveArt must be a Folder" end
	local pending=Instance.new("Folder")
	pending.Name=kind
	local turn=CFrame.Angles(0,math.pi,0)
	for _, role in ipairs({"BODY","LENS"}) do
		local original=Calibration.unique(root,"TZ_"..kind.."_"..role)
		if original and original:IsA("Model") then
			local mesh,count=nil,0
			for _, child in ipairs(original:GetDescendants()) do
				if child:IsA("MeshPart") then mesh,count=child,count+1 end
			end
			original=count==1 and mesh or nil
		end
		if not original or not original:IsA("MeshPart") or original.MeshId=="" or not original.Archivable then
			pending:Destroy()
			return false,"Expected one mesh for "..role
		end
		local size=original.Size/scale
		local cf=basis:ToObjectSpace(original.CFrame)
		local normalized=turn*(CFrame.new(cf.Position/scale)*cf.Rotation)
		-- The exported meshes must preserve the fixture axes; accepting a skewed
		-- per-node rotation would make axis-aligned footprint validation false.
		if normalized.UpVector:Dot(Vector3.yAxis)<.995
			or math.abs(normalized.RightVector:Dot(Vector3.xAxis))<.995
			or not Plan.validPiece(kind,role,size.X,size.Y,size.Z,normalized.X,normalized.Y,normalized.Z) then
			pending:Destroy()
			return false,"Objective footprint, ground anchor or rotation is invalid: "..role
		end
		local part=original:Clone()
		if not part then pending:Destroy(); return false,"Cannot clone "..role end
		for _, child in ipairs(part:GetChildren()) do
			if role=="LENS" or not child:IsA("SurfaceAppearance") then child:Destroy() end
		end
		part.Name,part.Size,part.CFrame=role,size,normalized
		part.PivotOffset=CFrame.identity
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		if role=="LENS" then part.TextureID=""; part.Material=Enum.Material.Neon end
		part.Parent=pending
	end
	pending:SetAttribute("TZArtVersion",Plan.VERSION)
	if not registry then
		registry=Instance.new("Folder")
		registry.Name,registry.Parent="TZ_ObjectiveArt",ServerStorage
	end
	local previous=registry:FindFirstChild(kind)
	if previous then previous:Destroy() end
	pending.Parent=registry
	return true,"Prepared local objective: "..kind
end

return Installer
