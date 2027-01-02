-- Studio edit mode only. No fetching, publishing or replacing collision parts.
local RunService=game:GetService("RunService")
local ServerStorage=game:GetService("ServerStorage")
local Enemy=require(script.Parent.SurvivalEnemyArtInstaller)
local Objective=require(script.Parent.SurvivalObjectiveInstaller)
local Visual=require(script.Parent.SurvivalVisualInstaller)
local Batch={}
local PREVIEW={
	"OPERATOR","VIEW","COIL","FROST","MEDIC",
	"START_ARC_NEAR","START_VEILLE_NEAR","START_BALISE_MAIN_NEAR",
	"RACK_RONDE_NEAR","RACK_MISTRAL_NEAR","RACK_ONDE_NEAR","RACK_PRISME_NEAR","RACK_HORIZON_NEAR",
	"START_ARC_FAR","START_VEILLE_FAR","START_BALISE_MAIN_FAR",
	"RACK_RONDE_FAR","RACK_MISTRAL_FAR","RACK_ONDE_FAR","RACK_PRISME_FAR","RACK_HORIZON_FAR",
}
local ENEMIES={WALKER=true,SPRINTER=true,BRUISER=true,BREAKER=true,PHASER=true}
local OBJECTS={RELAY=true,BEACON=true,MARKER=true,AID=true,ARMOR=true,SUPPLY=true}

function Batch.install(roots)
	assert(RunService:IsStudio() and not RunService:IsRunning(),"Studio edit mode only")
	local report={}
	local counted={}
	for _,root in ipairs(roots) do
		local tag=root.Name:upper():match("^TZ%-([A-Z0-9_]+)%-STUDIO$")
		if tag then counted[tag]=(counted[tag] or 0)+1 end
	end
	for _,root in ipairs(roots) do
		local tag=root.Name:upper():match("^TZ%-([A-Z0-9_]+)%-STUDIO$")
		local done,reason
		if not tag then reason="Select an imported TZ-…-STUDIO model"
		elseif counted[tag]~=1 then reason="Duplicate model: "..tag
		else
			local service=ENEMIES[tag] and Enemy or OBJECTS[tag] and Objective or Visual
			local ran,ok,message=pcall(service.install,root,tag)
			done=ran and ok
			reason=ran and message or tostring(ok)
			if done then
				local archive=ServerStorage:FindFirstChild("TZ_ImportSources")
				if not archive then
					archive=Instance.new("Folder")
					archive.Name,archive.Parent="TZ_ImportSources",ServerStorage
				end
				root.Parent=archive
			end
		end
		table.insert(report,{model=root.Name,ok=done==true,message=reason})
	end
	return report
end

-- Optional detached inspection tray. It is not the in-match equipment.
function Batch.preview()
	assert(RunService:IsStudio() and not RunService:IsRunning(),"Studio edit mode only")
	local registry=ServerStorage:FindFirstChild("TZ_VisualArt")
	local staged=Instance.new("Folder")
	staged.Name="TZ_Inspection"
	staged:SetAttribute("TZLocalPreview",true)
	local count=0
	for i,kind in ipairs(PREVIEW) do
		local source=registry and registry:FindFirstChild(kind)
		if source and source:GetAttribute("TZArtVersion")==1 then
			local origin=CFrame.new(((i-1)%5-2)*7,9,230+math.floor((i-1)/5)*9)
			local bucket=Instance.new("Model")
			bucket.Name,bucket.Parent=kind,staged
			for _,original in ipairs(source:GetChildren()) do
				if original:IsA("MeshPart") and original.MeshId~="" then
					local p=original:Clone()
					if p then
						p.CFrame=origin*p.CFrame
						p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
						p.Parent=bucket
						count+=1
					end
				end
			end
		end
	end
	local previous=workspace:FindFirstChild(staged.Name)
	if previous and not previous:GetAttribute("TZLocalPreview") then
		staged:Destroy()
		return 0
	end
	if previous then previous:Destroy() end
	staged.Parent=workspace
	return count
end

return Batch
