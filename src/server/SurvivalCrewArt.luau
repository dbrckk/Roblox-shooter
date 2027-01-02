-- Presentation only. Never replace character parts, motors or animation tracks.
local ServerStorage=game:GetService("ServerStorage")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local Plan=require(Shared.SurvivalCrewArtPlan)
local Rig=require(Shared.SurvivalEnemyArtPlan)
local Art={}
local folderName="TZOperatorVisuals"

local function source(name)
	local root=ServerStorage:FindFirstChild("TZ_VisualArt")
	local entry=root and root:FindFirstChild(name)
	return entry and entry:IsA("Folder") and entry:GetAttribute("TZArtVersion")==Plan.VERSION and entry or nil
end

local function mesh(group,role)
	local part=group:FindFirstChild(role)
	if not part or not part:IsA("MeshPart") or not part.Archivable or part.MeshId=="" then return nil end
	for _, child in ipairs(part:GetDescendants()) do
		if child.Parent~=part or not child:IsA("SurfaceAppearance") then return nil end
	end
	return part
end

local function passive(part)
	part.CanCollide,part.CanTouch,part.CanQuery,part.Massless=false,false,false,true
	part.Transparency=0
	return part
end

function Art.prepareView()
	local entry=source("VIEW")
	if not entry or ReplicatedStorage:FindFirstChild("TZ_CrewView") then return false end
	local staged=Instance.new("Folder")
	staged.Name="TZ_CrewView"
	for _, hand in ipairs(Plan.HANDS) do
		local original=mesh(entry,hand.role)
		if not original then staged:Destroy(); return false end
		local size=original.Size
		local cf=original.CFrame
		if not Plan.validHand(size.X,size.Y,size.Z,cf.X-hand.x,cf.Y,cf.Z) then
			staged:Destroy(); return false
		end
		local part=original:Clone()
		if not part then staged:Destroy(); return false end
		passive(part)
		part.Anchored,part.CastShadow=true,false
		part.Parent=staged
	end
	staged:SetAttribute("TZArtVersion",Plan.VERSION)
	staged.Parent=ReplicatedStorage
	return true
end

function Art.mount(character)
	if not character or not character.Parent or character:FindFirstChild(folderName) then return false end
	local entry=source("OPERATOR")
	local hum=character:FindFirstChildOfClass("Humanoid")
	if not entry or not hum or hum.Health<=0 or hum.RigType~=Enum.HumanoidRigType.R6 then return false end
	local sizeScale=character:GetScale()
	local bindings={}
	for _, row in ipairs(Rig.PARTS) do
		local suffix,limb,px,py=table.unpack(row)
		local part=mesh(entry,suffix)
		local body=character:FindFirstChild(limb)
		if not part or not body or not body:IsA("BasePart")
			or body.Transparency>=1
			or not Plan.validLimb(limb,body.Size.X,body.Size.Y,body.Size.Z,sizeScale) then return false end
		local localCF=CFrame.new(px,-py,0)*part.CFrame
		if not Rig.validPiece(part.Size.X,part.Size.Y,part.Size.Z,localCF.X,localCF.Y,localCF.Z) then return false end
		table.insert(bindings,{mesh=part,body=body,offset=localCF})
	end
	local staged=Instance.new("Folder")
	staged.Name=folderName
	for _, binding in ipairs(bindings) do
		local part=binding.mesh:Clone()
		if not part then staged:Destroy(); return false end
		passive(part)
		part.Name=binding.body.Name.." Visual"
		part.Size*=sizeScale
		local cf=binding.offset
		part.CFrame=binding.body.CFrame*CFrame.new(cf.Position*sizeScale)*cf.Rotation
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=binding.body,part,part
		part.Anchored=false
		part.Parent=staged
	end
	staged.Parent=character
	for _, binding in ipairs(bindings) do
		binding.body.Transparency=1
		if binding.body.Name=="Head" then
			for _, child in ipairs(binding.body:GetChildren()) do
				if child:IsA("Decal") then child.Transparency=1 end
			end
		end
	end
	character:SetAttribute("TZOperatorVisual","MOUNTED")
	return true
end
return Art
