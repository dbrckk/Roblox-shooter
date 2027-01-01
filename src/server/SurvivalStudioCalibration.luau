-- Import-space basis recovered from the removable, symmetric calibration cubes.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.SurvivalEnemyArtPlan)
local Calibration = {}

function Calibration.unique(root,name)
	local found
	for _, node in ipairs(root:GetDescendants()) do
		if (node.Name==name or node.Name==name.."_MESH") and (node:IsA("MeshPart") or node:IsA("Model")) then
			if not found or found:IsDescendantOf(node) then
				found=node
			elseif not node:IsDescendantOf(found) then
				return nil
			end
		end
	end
	return found
end

local function center(node)
	if not node then return nil end
	if node:IsA("MeshPart") then return node.Position end
	return (node:GetBoundingBox()).Position
end

function Calibration.read(root)
	local o=center(Calibration.unique(root,"TZ_CAL_O"))
	local x=center(Calibration.unique(root,"TZ_CAL_X"))
	local y=center(Calibration.unique(root,"TZ_CAL_Y"))
	local z=center(Calibration.unique(root,"TZ_CAL_Z"))
	if not (o and x and y and z) then return nil,"Four uniquely named calibration markers required" end
	x,y,z=x-o,y-o,z-o
	local ux,uy,uz=x.Unit,y.Unit,z.Unit
	local scale=Plan.calibrationScale(x.Magnitude,y.Magnitude,z.Magnitude,
		ux:Dot(uy),ux:Dot(uz),uy:Dot(uz),ux:Cross(uy):Dot(uz))
	if not scale then return nil,"Calibration axes are mirrored, skewed or scaled unevenly" end

	local basis=CFrame.fromMatrix(o,ux,uy,uz)
	return basis,scale
end

return Calibration
