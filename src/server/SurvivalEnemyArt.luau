-- Optional authored meshes mounted over the unchanged authoritative R6 combat rig.
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.SurvivalEnemyArtPlan)
local Art = {}

function Art.mount(enemy,kind,scale)
	local root=ServerStorage:FindFirstChild("TZ_EnemyArt")
	local entry=root and root:FindFirstChild(kind)
	enemy:SetAttribute("TZVisualState","NATIVE_FALLBACK")
	if not entry or not entry:IsA("Folder") or entry:GetAttribute("TZArtVersion")~=Plan.VERSION then return false end
	local assembled={}
	for _, row in ipairs(Plan.PARTS) do
		local limbName=row[2]
		local bone=enemy:FindFirstChild(limbName)
		local bucket=entry:FindFirstChild(limbName)
		if not bone or not bone:IsA("BasePart") or not bucket or not bucket:IsA("Folder") then return false end
		local pieces=bucket:GetChildren()
		if #pieces<1 or #pieces>(kind=="BREAKER" and 7 or 1) then return false end
		for _, skin in ipairs(pieces) do
			if not skin:IsA("MeshPart") or skin.MeshId=="" or not skin.Archivable then return false end
			local offset=skin:GetAttribute("TZLimbOffset")
			local size=skin.Size
			if typeof(offset)~="CFrame" or not Plan.validPiece(size.X,size.Y,size.Z,offset.X,offset.Y,offset.Z) then
				return false
			end
			for _, child in ipairs(skin:GetDescendants()) do
				if not child:IsA("SurfaceAppearance") then return false end
			end
			table.insert(assembled,{bone=bone,template=skin,offset=offset})
		end
	end
	if #assembled>(kind=="BREAKER" and 36 or 6) then return false end

	local skins=Instance.new("Folder")
	skins.Name="TZVisualParts"
	for _, bound in ipairs(assembled) do
		local cf=bound.offset
		local clone=bound.template:Clone()
		if not clone then skins:Destroy(); return false end
		clone.Name=bound.bone.Name.." Visual"
		clone.Size=clone.Size*scale
		clone.CFrame=bound.bone.CFrame*(CFrame.new(cf.Position*scale)*cf.Rotation)
		clone.CanCollide,clone.CanTouch,clone.CanQuery,clone.Massless=false,false,false,true
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=bound.bone,clone,clone
		clone.Anchored=false
		clone.Parent=skins
	end
	skins.Parent=enemy
	for _, bound in ipairs(assembled) do bound.bone.Transparency=1 end
	for _, child in ipairs(enemy:GetChildren()) do
		local fallback=(kind=="BREAKER" and child.Name=="Breaker shoulder plate")
			or (kind=="PHASER" and (child.Name=="Phaser quartz fin" or child.Name=="Phaser chest prism"))
		if fallback and child:IsA("BasePart") then child.Transparency=1 end
	end
	enemy:SetAttribute("TZVisualState","MOUNTED")
	return true
end
return Art
