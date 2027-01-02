-- Presentation only: render limbs locally, never move the server-owned body or hit volumes.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Pose = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalPosePlan)

local DefensePlan=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalDefensePlan)

local FROST_TINT = Color3.fromRGB(142,215,237)
local LURE_TINT = Color3.fromRGB(255,195,112)
local function setSignal(rig,state)
	if rig.signalState==state then return end
	rig.signalState=state
	if state and not rig.signal then
		local gui=Instance.new("BillboardGui")
		gui.Name="DefenseStatus"
		gui.Adornee=rig.torso
		gui.StudsOffsetWorldSpace=Vector3.new(0,2.1,0)
		gui.Size=UDim2.fromOffset(23,19)
		gui.AlwaysOnTop=false
		gui.MaxDistance=60
		local text=Instance.new("TextLabel")
		text.Size=UDim2.fromScale(1,1)
		text.BackgroundTransparency=.22
		text.BackgroundColor3=Color3.fromRGB(22,31,37)
		text.Font=Enum.Font.GothamBold
		text.TextSize=15
		text.Parent=gui
		rig.signal,rig.signalText=gui,text
		gui.Parent=rig.torso
	end
	if rig.signal then
		rig.signal.Enabled=state~=nil
		if state then
			rig.signalText.Text=state=="LURE" and "↪" or "❄"
			rig.signalText.TextColor3=state=="LURE" and LURE_TINT or FROST_TINT
		end
	end
end

local function reset(rig)
	setSignal(rig,nil)
	if rig.iced and rig.torso.Parent then rig.torso.Color=rig.uniform end
	rig.active,rig.iced,rig.pace=false,false,0
	for _,motor in ipairs({rig.l,rig.r,rig.ll,rig.rl}) do
		if motor.Parent then motor.Transform=CFrame.identity end
	end
end

local function discard(rig)
	reset(rig)
	if rig.signal then rig.signal:Destroy() end
end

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
		if not folder then
			for _,rig in pairs(cache) do discard(rig) end
			table.clear(cache)
			return
		end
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
								l=l,r=r,ll=ll,rl=rl,phase=0,pace=0,active=false,
								kind=model:GetAttribute("IYSurvivalKind") or "WALKER"}
						end
					end
				end
			end
		end
		local now = workspace:GetServerTimeNow()
		local touch=UserInputService.TouchEnabled
		local maxDistance=touch and mobileRange or desktopRange
		local signalDistance=touch and 42 or 60
		local waveLive=workspace:GetAttribute("IYSurvivalStage")=="WAVE"
		local reduced = GuiService.ReducedMotionEnabled
		for model, rig in pairs(cache) do
			if model.Parent ~= folder or not rig.root.Parent or not rig.l.Parent
				or not rig.r.Parent or not rig.ll.Parent or not rig.rl.Parent then
				discard(rig)
				cache[model] = nil
			else
				local distance=(rig.root.Position-camera.CFrame.Position).Magnitude
				if distance<=maxDistance then
					rig.active = true
					local field=now<(model:GetAttribute("TZFieldFrostUntil") or 0)
					local iced=waveLive and (field or now<(model:GetAttribute("IYFrostUntil") or 0))
					local lured=now<(model:GetAttribute("TZLuredUntil") or 0)
					local windup=model:GetAttribute("IYAttackWindupUntil")
					setSignal(rig,DefensePlan.signal(waveLive,now,distance,signalDistance,windup,iced,lured))
					if iced ~= rig.iced then
						rig.iced = iced
						rig.torso.Color = iced and rig.uniform:Lerp(FROST_TINT,.76) or rig.uniform
					end
					local velocity = rig.root.AssemblyLinearVelocity
					local pace = Pose.smoothPace(rig.pace,math.sqrt(velocity.X^2+velocity.Z^2),step)
					rig.pace=pace
					rig.phase=Pose.advance(rig.kind,rig.phase,pace,step)
					local lp,rp,lr,rr,lh,rh=Pose.pose(rig.kind,rig.phase,pace,now,
						windup,model:GetAttribute("IYAttackWindupAt"),
						model:GetAttribute("IYAttackSwingAt"),model:GetAttribute("TZBossCueAt"),
						model:GetAttribute("TZBossReleaseAt"),reduced)
					rig.l.Transform=CFrame.Angles(lp,0,lr)
					rig.r.Transform=CFrame.Angles(rp,0,rr)
					rig.ll.Transform=CFrame.Angles(lh,0,0)
					rig.rl.Transform=CFrame.Angles(rh,0,0)
				elseif rig.active then
					reset(rig)
				end
			end
		end
	end)
end
