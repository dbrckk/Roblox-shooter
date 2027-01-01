-- Run in the Roblox Studio Command Bar in a local copy of the place.
-- Put the four imported MeshParts under workspace.IRON_YARD_FittedInputs.
-- Select one anchored BasePart in the viewport as the review floor marker.
-- Only cloned previews are created; source assets and gameplay parts are not changed.
local Selection = game:GetService("Selection")
local RunService = game:GetService("RunService")

assert(RunService:IsStudio() and not RunService:IsRunning(),
	"Use the Studio Command Bar in Edit mode, not a running game")

local inputName = "IRON_YARD_FittedInputs"
local outputName = "IRON_YARD_FittedReview"
local inputs = assert(workspace:FindFirstChild(inputName), "Create " .. inputName .. " in Workspace")
assert(inputs:IsA("Folder"), inputName .. " must be a Folder")
assert(not workspace:FindFirstChild(outputName), "Remove the previous review folder before running again")

local selection = Selection:Get()
assert(#selection == 1 and selection[1]:IsA("BasePart") and selection[1].Anchored
	and selection[1]:IsDescendantOf(workspace) and not selection[1]:IsDescendantOf(inputs),
	"Select a single anchored floor marker in Workspace, outside the input folder")
local marker = selection[1]

local targets = {
	{ name = "iy_v3_fitted_short", size = Vector3.new(24, 15, 22), label = "01  /  SHORT" },
	{ name = "iy_v3_fitted_medium", size = Vector3.new(24, 21, 22), label = "02  /  MEDIUM" },
	{ name = "iy_v3_fitted_tall", size = Vector3.new(24, 27, 22), label = "03  /  TALL" },
	{ name = "iy_v3_fitted_crate", size = Vector3.new(9, 3.7, 9), label = "04  /  CRATE" },
}
local tolerance = 0.02
local sources = {}
for _, target in ipairs(targets) do
	local match = nil
	for _, child in ipairs(inputs:GetChildren()) do
		if child.Name == target.name then
			assert(not match, "Duplicate input: " .. target.name)
			match = child
		end
	end
	assert(match and match:IsA("MeshPart") and match.Archivable,
		"Missing archivable MeshPart: " .. target.name)
	local size = match.Size
	local scale = target.size.X / size.X
	assert(math.abs(size.Y * scale / target.size.Y - 1) <= tolerance
		and math.abs(size.Z * scale / target.size.Z - 1) <= tolerance,
		"Imported proportions do not match (check axes and scaling): " .. target.name)
	sources[target.name] = { instance = match, scale = scale }
end

-- Construct off-tree; an error must not leave a partial line-up in Workspace.
local review = Instance.new("Folder")
review.Name = outputName
local ground = marker.Position.Y + marker.Size.Y / 2
assert(marker.CFrame.UpVector.Y > 0.9999, "Select a flat floor marker")
local _, heading = marker.CFrame:ToOrientation()
local stage = CFrame.new(marker.Position.X, ground, marker.Position.Z)
	* CFrame.Angles(0, heading, 0)
for i, target in ipairs(targets) do
	-- Set outer review pieces beside the marker, at the same floor height.
	local offset = (i - 2.5) * 32
	local origin = stage * CFrame.new(offset, 0, 0)
	local source = sources[target.name]
	local clone = assert(source.instance:Clone(), "Could not clone " .. target.name)
	-- Preserve only visuals. No scripts, constraints, sounds or emitters are copied.
	for _, child in ipairs(clone:GetChildren()) do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	clone.Name = target.name
	clone.Size = source.instance.Size * source.scale
	clone.Anchored, clone.CanCollide, clone.CanTouch, clone.CanQuery = true, false, false, false
	clone.CFrame = origin * CFrame.new(0, clone.Size.Y / 2, 0)
	clone.Parent = review

	local box = Instance.new("Part")
	box.Name = target.name .. "_expected_bounds"
	box.Size = target.size
	box.CFrame = origin * CFrame.new(0, target.size.Y / 2, 0)
	box.Transparency = 1
	box.Anchored, box.CanCollide, box.CanTouch, box.CanQuery = true, false, false, false
	box.Parent = review
	local wire = Instance.new("SelectionBox")
	wire.Name = "ExpectedBounds"
	wire.Adornee = box
	wire.Color3 = Color3.fromRGB(255, 184, 77)
	wire.LineThickness = .04
	wire.SurfaceTransparency = 1
	wire.Parent = box

	local sign = Instance.new("BillboardGui")
	sign.Name = "SlotLabel"
	sign.Size = UDim2.fromOffset(168, 28)
	sign.StudsOffsetWorldSpace = Vector3.new(0, target.size.Y/2 + 1.5, 0)
	sign.MaxDistance = 150
	sign.Adornee = box
	sign.Parent = box
	local message = Instance.new("TextLabel")
	message.Size = UDim2.fromScale(1, 1)
	message.BackgroundColor3 = Color3.fromRGB(19, 28, 36)
	message.TextColor3 = Color3.fromRGB(255, 224, 172)
	message.Font = Enum.Font.GothamBold
	message.TextSize = 14
	message.Text = target.label
	message.Parent = sign
end

review.Parent = workspace
Selection:Set({ review })
print("IRON YARD: review line-up created. Delete " .. outputName .. " when done; do not save it to the live place.")
