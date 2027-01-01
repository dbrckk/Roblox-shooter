local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Thumbnail={}

function Thumbnail.mount(id,button)
	local registry=ReplicatedStorage:FindFirstChild("TZ_ModulePreviews")
	local group=registry and registry:FindFirstChild(id)
	local body=group and group:FindFirstChild("BODY")
	local lens=group and group:FindFirstChild("LENS")
	if not body or not body:IsA("MeshPart") or not lens or not lens:IsA("MeshPart")
		or not body.Archivable or not lens.Archivable then return nil end
	local frame=Instance.new("ViewportFrame")
	frame.Name="ModuleArt"
	frame.AnchorPoint=Vector2.new(1,.5)
	frame.Position=UDim2.new(1,-5,.5,0)
	frame.Size=UDim2.fromOffset(43,43)
	frame.BackgroundTransparency,frame.BorderSizePixel=1,0
	frame.Active,frame.Selectable,frame.ZIndex=false,false,22
	frame.Ambient=Color3.fromRGB(180,190,192)
	frame.LightColor=Color3.fromRGB(255,235,214)
	frame.LightDirection=Vector3.new(-.6,-.8,-1)
	local model=Instance.new("Model")
	model.Name="Static module"
	model.Parent=frame
	body:Clone().Parent=model
	lens:Clone().Parent=model
	local cf,size=model:GetBoundingBox()
	local cam=Instance.new("Camera")
	cam.FieldOfView=36
	cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(1.0,.62,-1.7).Unit*math.max(1,size.Magnitude*1.72),cf.Position)
	cam.Parent=frame
	frame.CurrentCamera=cam
	frame.Parent=button
	return frame
end

return Thumbnail
