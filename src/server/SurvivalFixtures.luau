-- Fixed, purely visual work lights in the survival variant of the terminal.
local Fixtures = {}

local function element(folder, name, size, pos, color, material)
	local item = Instance.new("Part")
	item.Name,item.Size,item.Position,item.Color,item.Material = name,size,pos,color,material
	item.Anchored,item.CanCollide,item.CanTouch,item.CanQuery,item.CastShadow = true,false,false,false,false
	item.Parent = folder
	return item
end

function Fixtures.apply()
	if workspace:FindFirstChild("IronYardSurvivalLights") then return end
	local folder = Instance.new("Folder")
	folder.Name = "IronYardSurvivalLights"
	for i, entry in ipairs({
		Vector3.new(-51,0,40), Vector3.new(51,0,-34),
		Vector3.new(-16,0,145), Vector3.new(16,0,145),
	}) do
		local suffix = tostring(i)
		element(folder,"Emergency light base "..suffix,Vector3.new(1.7,.3,1.7),
			entry+Vector3.new(0,.15,0),Color3.fromRGB(57,61,65),Enum.Material.Metal)
		element(folder,"Emergency light standard "..suffix,Vector3.new(.45,8.2,.45),
			entry+Vector3.new(0,4.1,0),Color3.fromRGB(72,81,86),Enum.Material.Metal)
		element(folder,"Work light housing "..suffix,Vector3.new(2.0,.62,.9),
			entry+Vector3.new(0,8.3,0),Color3.fromRGB(36,43,47),Enum.Material.Metal)
		local lens = element(folder,"Work light lens "..suffix,Vector3.new(1.74,.26,.12),
			entry+Vector3.new(0,8.29,-.48),Color3.fromRGB(231,153,87),Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Name,light.Color,light.Brightness,light.Range = "IYWorkLight",lens.Color,.85,19
		light.Shadows = false
		light.Parent = lens
	end
	folder.Parent = workspace
end

return Fixtures
