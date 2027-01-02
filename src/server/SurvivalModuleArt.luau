-- Only three bounded, passive presentation templates are replicated.
local ServerStorage=game:GetService("ServerStorage")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Art={}

function Art.prepare()
	local source=ServerStorage:FindFirstChild("TZ_VisualArt")
	if not source or ReplicatedStorage:FindFirstChild("TZ_ModulePreviews") then return 0 end
	local registry=Instance.new("Folder")
	registry.Name="TZ_ModulePreviews"
	local count=0
	for _,kind in ipairs({"COIL","FROST","MEDIC"}) do
		local original=source:FindFirstChild(kind)
		local staged=Instance.new("Folder")
		staged.Name=kind
		if original and original:GetAttribute("TZArtVersion")==1 then
			for _,role in ipairs({"BODY","LENS"}) do
				local part=original:FindFirstChild(role)
				if not part or not part:IsA("MeshPart") or not part.Archivable
					or part.MeshId=="" or part.Size.Magnitude>4 or part.Position.Magnitude>3 then break end
				local copy=part:Clone()
				if not copy then break end
				for _,child in ipairs(copy:GetChildren()) do
					if not child:IsA("SurfaceAppearance") then child:Destroy() end
				end
				copy.Anchored,copy.CanCollide,copy.CanTouch,copy.CanQuery,copy.CastShadow=true,false,false,false,false
				copy.Transparency=0
				copy.Parent=staged
			end
		end
		if #staged:GetChildren()==2 then
			staged.Parent=registry
			count+=1
		else staged:Destroy() end
	end
	if count==0 then registry:Destroy() else registry.Parent=ReplicatedStorage end
	return count
end

return Art
