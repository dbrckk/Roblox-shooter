-- Presentation only: render limbs locally, never move the server-owned body or hit volumes.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FROST_TINT = Color3.fromRGB(142,215,237)

local function joint(torso, name)
	local item = torso:FindFirstChild(name)
	return item and item:IsA("Motor6D") and item or nil
end

return function()
	local cache, accumulator, scan = {},0,0
	local mobileRange, desktopRange = 78,115
	RunService.PreSimulation:Connect(function(delta)
		accumulator += delta
		scan += delta
		if accumulator < 1/30 then return end
		local step = math.min(accumulator,.10)
		accumulator = 0
		local camera = workspace.CurrentCamera
		if not camera then return end
		local folder = workspace:FindFirstChild("IronYardSurvivalEnemies")
		if not folder then table.clear(cache); return end
		if scan >= .19 then
			scan = 0
			for _, model in ipairs(folder:GetChildren()) do
				if not cache[model] and model:IsA("Model") then
					local torso = model:FindFirstChild("Torso")
					local root = model:FindFirstChild("HumanoidRootPart")
					if torso and root then
						local l,r = joint(torso,"Left Shoulder"),joint(torso,"Right Shoulder")
						local ll,rl = joint(torso,"Left Hip"),joint(torso,"Right Hip")
						if l and r and ll and rl then
							cache[model] = {root=root,torso=torso,uniform=torso.Color,iced=false,
								l=l,r=r,ll=ll,rl=rl,phase=0,active=false}
						end
					end
				end
			end
		end
		local now = workspace:GetServerTimeNow()
		local maxDistance = UserInputService.TouchEnabled and mobileRange or desktopRange
		local reduced = GuiService.ReducedMotionEnabled
		for model, rig in pairs(cache) do
			if model.Parent ~= folder or not rig.root.Parent or not rig.l.Parent
				or not rig.r.Parent or not rig.ll.Parent or not rig.rl.Parent then
				cache[model] = nil
			elseif (rig.root.Position-camera.CFrame.Position).Magnitude <= maxDistance then
				rig.active = true
				local iced = now < (model:GetAttribute("IYFrostUntil") or 0)
				if iced ~= rig.iced then
					rig.iced = iced
					rig.torso.Color = iced and rig.uniform:Lerp(FROST_TINT,.76) or rig.uniform
				end
				local velocity = rig.root.AssemblyLinearVelocity
				local pace = math.sqrt(velocity.X^2+velocity.Z^2)
				rig.phase = (rig.phase+step*math.clamp(pace*.72,0,13)) % (2*math.pi)
				local stride = reduced and 0 or math.sin(rig.phase)*math.min(.48,pace*.046)
				local windup = model:GetAttribute("IYAttackWindupUntil")
				local from = model:GetAttribute("IYAttackWindupAt")
				local swing = model:GetAttribute("IYAttackSwingAt")
				local raise = 0
				if typeof(windup) == "number" and typeof(from) == "number" and windup > from then
					local a = math.clamp((now-from)/(windup-from),0,1)
					raise = -.95 * a
				elseif typeof(swing) == "number" and now-swing >= 0 and now-swing < .26 then
					raise = .80 * (1-(now-swing)/.26)
				end
				rig.l.Transform = CFrame.Angles(raise-stride*.46,0,.06)
				rig.r.Transform = CFrame.Angles(raise+stride*.46,0,-.06)
				rig.ll.Transform = CFrame.Angles(stride,0,0)
				rig.rl.Transform = CFrame.Angles(-stride,0,0)
			elseif rig.active then
				rig.active = false
				if rig.iced then rig.torso.Color,rig.iced = rig.uniform,false end
				rig.l.Transform,rig.r.Transform,rig.ll.Transform,rig.rl.Transform =
					CFrame.identity,CFrame.identity,CFrame.identity,CFrame.identity
			end
		end
	end)
end
