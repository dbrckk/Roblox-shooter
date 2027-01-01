-- Studio-only client preview for the locally running IRON YARD arena.
-- 1. In a LOCAL copy of the place, import the four fitted MeshParts under
--    ReplicatedStorage.IRON_YARD_FittedInputs with names matching their GLB basenames.
-- 2. Start a Studio play test. Use the CLIENT Command Bar and paste this file.
-- 3. To restore the original appearance: workspace.IRON_YARD_InPlaceReview:Destroy()
-- Optionally include both pallet variants; with neither, the four-file pack still works.
-- No uploads or server changes. Never save the input folder to the live place.
local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and RunService:IsRunning() and RunService:IsClient(),
	"Use the client Command Bar in a local Roblox Studio play test")

local inputs = assert(game:GetService("ReplicatedStorage"):FindFirstChild("IRON_YARD_FittedInputs"), "Missing fitted MeshPart inputs")
local arena = assert(workspace:FindFirstChild("NeonStrikeArena"), "Wait for IRON YARD to finish loading")
local reviewName = "IRON_YARD_InPlaceReview"
assert(inputs:IsA("Folder") and arena:IsA("Folder"), "Unexpected input or arena hierarchy")
assert(not workspace:FindFirstChild(reviewName), "Remove the previous preview before running again")

local tolerance = .02
local sources = {}
local expectedSizes = {
	short = Vector3.new(24, 15, 22),
	medium = Vector3.new(24, 21, 22),
	tall = Vector3.new(24, 27, 22),
	crate = Vector3.new(9, 3.7, 9),
}
local function near(a, b)
	return math.abs(a / b - 1) <= tolerance
end

local function loadSource(slot, expected, required)
	local name = "iy_v3_fitted_" .. slot
	local part = nil
	for _, child in ipairs(inputs:GetChildren()) do
		if child.Name == name then
			assert(not part, "Duplicate input: " .. name)
			part = child
		end
	end
	if not part and not required then return false end
	assert(part and part:IsA("MeshPart") and part.Archivable, "Missing archivable MeshPart: " .. name)
	local k = expected.X / part.Size.X
	assert(near(part.Size.Y * k, expected.Y) and near(part.Size.Z * k, expected.Z),
		"Imported proportions do not match: " .. name)
	sources[slot] = { instance = part, size = part.Size * k }
	return true
end
for slot, expected in pairs(expectedSizes) do
	loadSource(slot, expected, true)
end
local wrapped = loadSource("wrapped_freight", expectedSizes.crate, false)
local cage = loadSource("steel_cage", expectedSizes.crate, false)
assert(wrapped == cage, "Import both optional pallet variants, or neither")
-- Match PalletVisualPlan.STYLE_BY_INDEX on the existing five collider names.
local palletSlots = { "crate", "wrapped_freight", "steel_cage", "crate", "wrapped_freight" }

-- MapService.buildArena creates these direct children and supplies their authoritative CFrames.
local placements, hidden, names = {}, {}, {}
local containerKeys, palletKeys = {}, {}
local containerCount, crateCount = 0, 0
for _, part in ipairs(arena:GetChildren()) do
	local containerKey = part.Name:match("^CONTAINER / (%-?%d+:%-?%d+)$")
	local crateKey = part.Name:match("^INDUSTRIAL / pallet stack ([1-5])$")
	if containerKey or crateKey then
		assert(part:IsA("BasePart") and part.Anchored and part.CanCollide
			and part:GetAttribute("MantleTarget") == true, "Unexpected collider: " .. part.Name)
		assert(not names[part.Name], "Duplicate collider: " .. part.Name)
		names[part.Name] = true
		local slot = "crate"
		if containerKey then
			local h = part.Size.Y
			slot = near(h, 15) and "short" or near(h, 21) and "medium" or near(h, 27) and "tall" or nil
			assert(slot, "Unrecognized container height: " .. part.Name)
			local rim = arena:FindFirstChild("CONTAINER / top rim " .. containerKey)
			assert(rim and rim:IsA("BasePart") and not rim.CanCollide and not rim.CanQuery,
				"Unexpected or missing decorative rim: " .. part.Name)
			hidden[rim] = rim.LocalTransparencyModifier
			containerKeys[containerKey] = true
			containerCount = containerCount + 1
		else
			local index = tonumber(crateKey)
			palletKeys[string.format("IY-%02d", index)] = true
			if wrapped then slot = palletSlots[index] end
			crateCount = crateCount + 1
		end
		local expected = expectedSizes[slot] or expectedSizes.crate
		assert(near(part.Size.X, expected.X) and near(part.Size.Y, expected.Y)
			and near(part.Size.Z, expected.Z), "Arena collider dimensions changed: " .. part.Name)
		hidden[part] = part.LocalTransparencyModifier
		table.insert(placements, { collider = part, slot = slot })
	end
end
assert(containerCount == 8 and crateCount == 5,
	"Arena incomplete or layout changed; expected 8 containers and 5 pallet stacks")

-- The old procedural details extend past the boxes in places. Hide just the
-- exact selected freight/pallet styles locally to prevent double outlines.
local decor = assert(arena:FindFirstChild("NeonStrikeDecor"), "Wait for arena decor to load")
local freight = assert(arena:FindFirstChild("FreightLandmarks"), "Wait for freight decor to load")
local oldDecor, oldLabels = {}, {}
local function hideDecor(part)
	if part:IsA("BasePart") and not part.CanCollide and not part.CanQuery then
		oldDecor[part] = part.Transparency
		for _, child in ipairs(part:GetChildren()) do
			if child:IsA("SurfaceGui") then oldLabels[child] = child.Enabled end
		end
	end
end
for _, child in ipairs(decor:GetChildren()) do
	local key = child.Name:match("^FREIGHT / [%a ]+ (%-?%d+:%-?%d+)")
	if key and containerKeys[key] then hideDecor(child) end
end
for _, child in ipairs(freight:GetChildren()) do
	local key = child.Name:match("^PALLET / (IY%-%d%d) / ")
	if key and palletKeys[key] then hideDecor(child) end
end

local review = Instance.new("Folder")
review.Name = reviewName
for _, placement in ipairs(placements) do
	local source = sources[placement.slot]
	local clone = assert(source.instance:Clone(), "Cannot clone " .. placement.slot)
	for _, child in ipairs(clone:GetChildren()) do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	clone.Name = placement.collider.Name
	clone.Size = source.size
	clone.Anchored, clone.CanCollide, clone.CanTouch, clone.CanQuery = true, false, false, false
	clone.Transparency, clone.LocalTransparencyModifier = 0, 0
	clone.CFrame = placement.collider.CFrame * CFrame.new(0,
		(source.size.Y - placement.collider.Size.Y) / 2, 0)
	clone.Parent = review
end

-- LocalTransparencyModifier does not change the authoritative collisions or raycasts.
review.Destroying:Connect(function()
	for original, previous in pairs(hidden) do
		if original.Parent then
			original.LocalTransparencyModifier = previous
		end
	end
	for part, previous in pairs(oldDecor) do
		if part.Parent then part.Transparency = previous end
	end
	for label, enabled in pairs(oldLabels) do
		if label.Parent then label.Enabled = enabled end
	end
end)
review.Parent = workspace
for part in pairs(oldDecor) do part.Transparency = 1 end
for label in pairs(oldLabels) do label.Enabled = false end
for original in pairs(hidden) do
	original.LocalTransparencyModifier = 1
end
print(("IRON YARD local visual review: %d containers, %d pallet stacks"):format(containerCount, crateCount))
