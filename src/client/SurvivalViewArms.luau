-- Upgrade a complete pair once the mesh content is available. The old arms
-- remain installed while assets replicate, load, or fail permission checks.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ContentProvider=game:GetService("ContentProvider")
local Plan=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SurvivalCrewArtPlan"))
local Arms={}
local attempted,ready,parts

function Arms.get()
	if workspace:GetAttribute("IronYardMatchMode")~="SURVIVAL" then return nil,nil end
	local group=ReplicatedStorage:FindFirstChild("TZ_CrewView")
	if not group or not group:IsA("Folder") or group:GetAttribute("TZArtVersion")~=Plan.VERSION then return nil,nil end
	if group==attempted then
		if ready==group then return group,parts end
		return nil,nil
	end
	local pair,ids,seen={},{},{}
	for _,hand in ipairs(Plan.HANDS) do
		local model=group:FindFirstChild(hand.role)
		if not model or not model:IsA("MeshPart") or not model.Archivable or model.MeshId=="" then return nil,nil end
		local size,cf=model.Size,model.CFrame
		if not Plan.validHand(size.X,size.Y,size.Z,cf.X-hand.x,cf.Y,cf.Z) then return nil,nil end
		pair[hand.side]={
			model=model,
			offset=CFrame.new((cf.Position-Vector3.new(hand.x,0,0))*Plan.VIEW_SCALE)*cf.Rotation,
		}
		for _,id in ipairs({model.MeshId,model.TextureID}) do
			if id~="" and not seen[id] then
				seen[id]=true
				table.insert(ids,id)
			end
		end
	end
	attempted=group
	task.defer(function()
		local failed,count=false,0
		local ok=pcall(function()
			ContentProvider:PreloadAsync(ids,function(_,status)
				count+=1
				if status~=Enum.AssetFetchStatus.Success then failed=true end
			end)
		end)
		if ok and not failed and count>=#ids and attempted==group and group.Parent==ReplicatedStorage then
			ready,parts=group,pair
		end
	end)
	return nil,nil
end
Arms.SCALE=Plan.VIEW_SCALE
return Arms
