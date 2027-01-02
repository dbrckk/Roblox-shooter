-- Edit-mode importer for original Terminal Zero props. No cloud calls.
local RunService=game:GetService("RunService")
local ServerStorage=game:GetService("ServerStorage")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Calibration=require(script.Parent.SurvivalStudioCalibration)
local EnemyPlan=require(Shared.SurvivalEnemyArtPlan)
local Installer={}

local ARCHITECTURE={
	CROSSING_WEST_FRAME=Vector3.new(14.72,9.98,15.395), CROSSING_EAST_FRAME=Vector3.new(14.72,9.98,15.395),
	CROSSING_WEST_INSET=Vector3.new(11.03,8.43,14.56), CROSSING_EAST_INSET=Vector3.new(11.03,8.43,14.56),
	HANGAR_PORTAL=Vector3.new(64,16,5.1), HANGAR_SHUTTER=Vector3.new(10.96,11,3.3),
	HANGAR_WALL_BAY=Vector3.new(12,16,3.6), HANGAR_ROOF_BAY=Vector3.new(12,1.8,7.1),
	HANGAR_DECK_TRIM=Vector3.new(64.6,2.7,52.4), HANGAR_RAMP_TRIM=Vector3.new(10.5,.72,33.75),
	HANGAR_LANDING_TRIM=Vector3.new(5.4,1.15,5), HANGAR_STEP_TRIM=Vector3.new(18,1.04,.25),
	HANGAR_TITLE=Vector3.new(15.1,2.03,.54), HANGAR_DIRECTION=Vector3.new(4.9,1.64,.45),
}
local HANDHELD={"START_ARC","START_VEILLE","START_BALISE_MAIN","RACK_RONDE","RACK_MISTRAL",
	"RACK_ONDE","RACK_PRISME","RACK_HORIZON"}

local function single(group)
	if not group or group:IsA("MeshPart") then return group end
	local result=nil
	for _, item in ipairs(group:GetDescendants()) do
		if item:IsA("MeshPart") then
			if result then return nil end
			result=item
		end
	end
	return result
end

local function roles(kind)
	if ARCHITECTURE[kind] then return {{kind,"MESH"}} end
	if kind=="OPERATOR" then
		local out={}
		for _, limb in ipairs(EnemyPlan.PARTS) do table.insert(out,{kind.."_"..limb[1],limb[1]}) end
		return out
	end
	if kind=="VIEW" then return {{"VIEW_LEFT","LEFT"},{"VIEW_RIGHT","RIGHT"}} end
	if kind=="COIL" or kind=="FROST" or kind=="MEDIC" then
		return {{kind.."_BODY","BODY"},{kind.."_LENS","LENS"}}
	end
	for _, id in ipairs(HANDHELD) do
		if kind==id.."_NEAR" or kind==id.."_FAR" then return {{kind,"MESH"}} end
	end
	return nil
end

function Installer.install(root,kind)
	if not RunService:IsStudio() or RunService:IsRunning() then return false,"Studio edit mode only" end
	local spec=roles(kind)
	if typeof(root)~="Instance" or not root:IsA("Model") or not root:IsDescendantOf(workspace) or not spec then
		return false,"Invalid visual root or kind"
	end
	local basis,scale=Calibration.read(root)
	if not basis then return false,scale end
	local registry=ServerStorage:FindFirstChild("TZ_VisualArt")
	if registry and not registry:IsA("Folder") then return false,"TZ_VisualArt must be a Folder" end
	local pending=Instance.new("Folder")
	pending.Name=kind
	local function reject(message)
		pending:Destroy()
		return false,message
	end
	for _, row in ipairs(spec) do
		local source=single(Calibration.unique(root,"TZ_"..row[1]))
		if not source or source.MeshId=="" or not source.Archivable then return reject("Invalid mesh: "..row[1]) end
		local size=source.Size/scale
		local cf=basis:ToObjectSpace(source.CFrame)
		local localCF=CFrame.Angles(0,math.pi,0)*(CFrame.new(cf.Position/scale)*cf.Rotation)
		local b=ARCHITECTURE[kind]
		if not (size.X>0 and size.Y>0 and size.Z>0)
			or (b and ((size-b).Magnitude>1.3 or localCF.Position.Magnitude>40
				or localCF.UpVector:Dot(Vector3.yAxis)<.995
				or math.abs(localCF.RightVector:Dot(Vector3.xAxis))<.995))
			or (not b and (size.Magnitude>10 or localCF.Position.Magnitude>10)) then
			return reject("Asset bounds or orientation rejected: "..row[1])
		end
		local item=source:Clone()
		if not item then return reject("Asset could not be cloned") end
		for _, child in ipairs(item:GetChildren()) do
			if not child:IsA("SurfaceAppearance") then child:Destroy() end
		end
		item.Name,item.Size,item.CFrame=row[2],size,localCF
		item.PivotOffset=CFrame.identity
		item.Anchored,item.CanCollide,item.CanTouch,item.CanQuery,item.CastShadow=true,false,false,false,false
		item.Parent=pending
	end
	pending:SetAttribute("TZArtVersion",1)
	if not registry then
		registry=Instance.new("Folder")
		registry.Name,registry.Parent="TZ_VisualArt",ServerStorage
	end
	local previous=registry:FindFirstChild(kind)
	if previous then previous:Destroy() end
	pending.Parent=registry
	return true,kind
end

return Installer
