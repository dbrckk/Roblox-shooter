-- Original industrial infected, using a lightweight server-owned R6 rig.
local Rig = {}
local EnemyArt = require(script.Parent.SurvivalEnemyArt)

local function part(model, name, size, offset, color, collide)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Color = name, size, offset, color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanTouch = collide, false
	p.CanQuery = collide or name == "Head" -- animated limbs are cosmetic; core hit volumes stay fixed
	p.Massless = name ~= "HumanoidRootPart" and name ~= "Torso"
	p.Parent = model
	return p
end
local function motor(parent, name, a, b, x, y)
	local m = Instance.new("Motor6D")
	m.Name, m.Part0, m.Part1, m.C0, m.C1 = name, a, b, x, y
	m.Parent = parent
	return m
end

function Rig.create(folder, pos, spec, serial)
	local model = Instance.new("Model")
	model.Name = spec.kind == "BREAKER" and "Brise-quai"
		or spec.kind == "PHASER" and "Déphaseur"
		or spec.kind == "BRUISER" and "Infecté lourd"
		or spec.kind == "SPRINTER" and "Infecté rapide" or "Infecté"
	model:SetAttribute("IronYardSurvivalEnemy", true)
	model:SetAttribute("IYSurvivalKind",spec.kind)
	local skin = Color3.fromRGB(119, 137, 108)
	local uniform = serial % 3 == 0 and Color3.fromRGB(120,74,44) or Color3.fromRGB(64,78,87)
	if spec.kind == "SPRINTER" then
		uniform = Color3.fromRGB(177,96,46)
	elseif spec.kind == "BRUISER" then
		uniform = Color3.fromRGB(84,58,112)
	elseif spec.kind == "BREAKER" then
		uniform = Color3.fromRGB(97,57,38)
		skin = Color3.fromRGB(185,141,100)
	elseif spec.kind == "PHASER" then
		uniform = Color3.fromRGB(64,46,99)
		skin = Color3.fromRGB(153,144,191)
	end
	local boots = Color3.fromRGB(48,55,59)
	local root = part(model, "HumanoidRootPart", Vector3.new(2,2,1), pos, boots, false)
	root.Transparency, root.CanQuery = 1, false
	local torso = part(model, "Torso", Vector3.new(2,2,1), pos, uniform, true)
	local head = part(model, "Head", Vector3.new(1.7,1,1), pos + Vector3.new(0,1.5,0), skin, false)
	motor(root, "RootJoint", root, torso, CFrame.new(), CFrame.new())
	motor(torso, "Neck", torso, head, CFrame.new(0,1,0), CFrame.new(0,-.5,0))
	for _, side in ipairs({-1,1}) do
		local prefix = side == -1 and "Left" or "Right"
		local arm = part(model, prefix .. " Arm", Vector3.new(1,2,1), pos + Vector3.new(side*1.5,0,0), skin, false)
		local leg = part(model, prefix .. " Leg", Vector3.new(1,2,1), pos + Vector3.new(side*.5,-2,0), boots, false)
		motor(torso,prefix.." Shoulder",torso,arm,
			CFrame.new(side, .5, 0) * CFrame.Angles(-1,0,0), CFrame.new(-side*.5,.5,0))
		motor(torso,prefix.." Hip",torso,leg,CFrame.new(side*.5,-1,0),CFrame.new(0,1,0))
	end
	if spec.kind=="BREAKER" then
		for _, sign in ipairs({-1,1}) do
			local plate = part(model,"Breaker shoulder plate",Vector3.new(.58,.42,1.14),
				torso.Position+Vector3.new(sign*.81,.82,0),Color3.fromRGB(246,175,84),false)
			plate.CanQuery,plate.CanTouch,plate.Massless = false,false,true
			local weld = Instance.new("WeldConstraint")
			weld.Part0,weld.Part1,weld.Parent = torso,plate,plate
		end
	end
	if spec.kind=="PHASER" then
		for i=1,3 do
			local trim = part(model,"Phaser quartz fin",Vector3.new(.23,.94-i*.13,.43),
				head.Position+Vector3.new((i-2)*.48,.57,.11),Color3.fromRGB(201,163,250),false)
			trim.CanCollide,trim.CanQuery,trim.CanTouch,trim.Massless=false,false,false,true
			trim.Material=Enum.Material.Neon
			local weld=Instance.new("WeldConstraint")
			weld.Part0,weld.Part1,weld.Parent=head,trim,trim
		end
		local badge=part(model,"Phaser chest prism",Vector3.new(.79,.7,.13),
			torso.Position+Vector3.new(0,.27,-.55),Color3.fromRGB(143,102,220),false)
		badge.CanQuery=false
		badge.Material=Enum.Material.Neon
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=torso,badge,badge
	end
	local hum = Instance.new("Humanoid")
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	if spec.kind=="PHASER" or spec.kind=="BREAKER" then
		hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.Subject
		hum.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOn
		hum.NameDisplayDistance,hum.HealthDisplayDistance=42,42
	end
	hum.MaxHealth, hum.Health, hum.WalkSpeed = spec.health, spec.health, spec.speed
	hum.Parent = model
	model.PrimaryPart = root
	if spec.scale ~= 1 then
		model:ScaleTo(spec.scale)
		-- ScaleTo keeps the root pivot; compensate so the larger model still
		-- starts with the same floor clearance.
		model:PivotTo(CFrame.new(pos + Vector3.new(0,(spec.scale-1)*3,0)))
	end
	EnemyArt.mount(model,spec.kind,spec.scale)
	model.Parent = folder
	pcall(function() root:SetNetworkOwner(nil) end)
	return { model = model, humanoid = hum, root = root, head = head, spec = spec, attackAt = 0, pathAt = 0 }
end

return Rig
