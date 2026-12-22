local DummyService = {}

local RESPAWN_DELAY = 5
DummyService.startZ = 26

local dummySpawns = table.freeze({
	Vector3.new(-12, 0, 10),
	Vector3.new(-8, 0, -17),
	Vector3.new(0, 0, -40),
	Vector3.new(9, 0, -63),
	Vector3.new(17, 0, -86),
})

function DummyService.positions()
    return ipairs(dummySpawns)
end

local function makePart(name, size, position, color, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Position = position
	part.Size = size
	part.Transparency = transparency or 0
	return part
end

local function updateHealthBar(barFill, healthText, humanoid)
	local maxHealth = math.max(humanoid.MaxHealth, 1)
	local health = math.max(humanoid.Health, 0)
	local ratio = math.clamp(health / maxHealth, 0, 1)

	barFill.Size = UDim2.fromScale(ratio, 1)
	healthText.Text = string.format("%d / %d", math.ceil(health), math.ceil(maxHealth))

	if ratio <= 0.3 then
		barFill.BackgroundColor3 = Color3.fromRGB(245, 82, 82)
	elseif ratio <= 0.6 then
		barFill.BackgroundColor3 = Color3.fromRGB(245, 192, 82)
	else
		barFill.BackgroundColor3 = Color3.fromRGB(77, 224, 128)
	end
end

local function addBillboard(model, head, humanoid, displayName)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TargetLabel"
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 180
	billboard.Size = UDim2.fromOffset(98, 36)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Position = UDim2.fromOffset(0, 0)
	label.Size = UDim2.new(1, 0, 0, 20)
	label.Text = displayName
	label.TextColor3 = Color3.fromRGB(255, 238, 168)
	label.TextSize = 11
	label.TextStrokeTransparency = 0.45
	label.Parent = billboard

	local shell = Instance.new("Frame")
	shell.Name = "HealthShell"
	shell.AnchorPoint = Vector2.new(0.5, 0)
	shell.BackgroundColor3 = Color3.fromRGB(18, 21, 28)
	shell.BorderSizePixel = 0
	shell.Position = UDim2.new(0.5, 0, 0, 20)
	shell.Size = UDim2.fromOffset(86, 14)
	shell.Parent = billboard

	local shellCorner = Instance.new("UICorner")
	shellCorner.CornerRadius = UDim.new(0, 4)
	shellCorner.Parent = shell

	local shellStroke = Instance.new("UIStroke")
	shellStroke.Color = Color3.fromRGB(80, 92, 112)
	shellStroke.Transparency = 0.2
	shellStroke.Thickness = 1
	shellStroke.Parent = shell

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.fromRGB(77, 224, 128)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = shell

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill

	local healthText = Instance.new("TextLabel")
	healthText.Name = "HealthText"
	healthText.BackgroundTransparency = 1
	healthText.Font = Enum.Font.GothamBold
	healthText.Position = UDim2.fromOffset(0, 20)
	healthText.Size = UDim2.new(1, 0, 0, 14)
	healthText.TextColor3 = Color3.fromRGB(235, 244, 255)
	healthText.TextSize = 10
	healthText.TextStrokeTransparency = 0.15
	healthText.ZIndex = 2
	healthText.Parent = billboard

	updateHealthBar(fill, healthText, humanoid)
	humanoid.HealthChanged:Connect(function()
		updateHealthBar(fill, healthText, humanoid)
	end)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
		updateHealthBar(fill, healthText, humanoid)
	end)

	return billboard, label, fill, healthText
end

local function spawn(folder, origin, spawnIndex, spar)
	local spawnPosition = origin + dummySpawns[spawnIndex]

	local model = Instance.new("Model")
	local offset = dummySpawns[spawnIndex]
	local distance = math.round(math.sqrt(offset.X ^ 2 + (offset.Z - DummyService.startZ) ^ 2))
	model.Name = string.format("TARGET %02d  /  %d STUDS", spawnIndex, distance)

	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1), spawnPosition + Vector3.new(0, 2.8, 0), Color3.fromRGB(70, 78, 94), 1)
	root.CanQuery = false
	root.Parent = model

	local torso = makePart("Torso", Vector3.new(2.1, 2.2, 1), spawnPosition + Vector3.new(0, 2.7, 0), Color3.fromRGB(77, 92, 122), 0)
	torso.Parent = model

	local head = makePart("Head", Vector3.new(1.25, 1.25, 1.25), spawnPosition + Vector3.new(0, 4.45, 0), Color3.fromRGB(235, 189, 145), 0)
	head.Shape = Enum.PartType.Ball
	head.Parent = model

	local leftArm = makePart("Left Arm", Vector3.new(0.65, 1.9, 0.65), spawnPosition + Vector3.new(-1.45, 2.75, 0), Color3.fromRGB(68, 80, 105), 0)
	leftArm.Parent = model

	local rightArm = makePart("Right Arm", Vector3.new(0.65, 1.9, 0.65), spawnPosition + Vector3.new(1.45, 2.75, 0), Color3.fromRGB(68, 80, 105), 0)
	rightArm.Parent = model

	local leftLeg = makePart("Left Leg", Vector3.new(0.75, 2, 0.75), spawnPosition + Vector3.new(-0.48, 1, 0), Color3.fromRGB(39, 45, 58), 0)
	leftLeg.Parent = model

	local rightLeg = makePart("Right Leg", Vector3.new(0.75, 2, 0.75), spawnPosition + Vector3.new(0.48, 1, 0), Color3.fromRGB(39, 45, 58), 0)
	rightLeg.Parent = model

	local targetMark = makePart("HeadshotMarker", Vector3.new(0.62, 0.08, 0.62), spawnPosition + Vector3.new(0, 4.45, 0.64), Color3.fromRGB(255, 76, 76), 0)
	targetMark.CanCollide = false
	targetMark.CanQuery = false
	targetMark.Parent = model

	local humanoid = Instance.new("Humanoid")
	humanoid.Name = "Humanoid"
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.Parent = model

	model.PrimaryPart = root
	local _, nameLabel = addBillboard(model, head, humanoid,
		spar and "SPARRING" or string.format("%02d · %d STUDS", spawnIndex, distance))
	humanoid.Died:Connect(function()
        if spar then return end
		nameLabel.Text = string.format("%02d · RESET %ds", spawnIndex, RESPAWN_DELAY)
		nameLabel.TextColor3 = Color3.fromRGB(255, 106, 106)
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("BasePart") then
				child.CanQuery = false
				child.Transparency = math.max(child.Transparency, 0.55)
			end
		end
		local deadline = os.clock() + RESPAWN_DELAY
		local function refresh()
			if model.Parent ~= folder or not folder:IsDescendantOf(workspace) then return end
			local left = deadline - os.clock()
			if left <= 0 then
				model:Destroy()
				spawn(folder, origin, spawnIndex)
				return
			end
			local seconds = math.ceil(left)
			nameLabel.Text = string.format("%02d · RESET %ds", spawnIndex, seconds)
			task.delay(math.max(0.02, left - seconds + 1), refresh)
		end
		task.delay(1, refresh)
	end)
	model.Parent = folder
    return model
end

function DummyService.spar(folder,origin)
    return spawn(folder,origin,3,true)
end

function DummyService.populate(folder, origin)
	for index in ipairs(dummySpawns) do
		spawn(folder, origin, index)
	end
end

return DummyService
