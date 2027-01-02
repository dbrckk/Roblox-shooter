-- Local-only teammate gestures and markers. No attributes, motors, or
-- collisions are written on the server, and the local camera rig is untouched.
local Players=game:GetService("Players")
local GuiService=game:GetService("GuiService")
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalPlan)
local View=require(Shared.SurvivalCrewRescueView)
local COLOR_DOWN=Color3.fromRGB(255,169,132)
local COLOR_HELP=Color3.fromRGB(148,236,205)
local JOINTS={{"Neck","Neck"},{"Left Shoulder","LeftShoulder"},{"Right Shoulder","RightShoulder"}}

local function makeMarker(gui,root)
	local board=Instance.new("BillboardGui")
	board.Name="TZRescueMarker"
	board.Adornee=root
	board.Size=UDim2.fromOffset(128,26)
	board.StudsOffsetWorldSpace=Vector3.new(0,3.8,0)
	board.MaxDistance=View.DISTANCE
	board.AlwaysOnTop=false
	local backing=Instance.new("Frame")
	backing.Size=UDim2.fromScale(1,1)
	backing.BackgroundColor3=Color3.fromRGB(19,28,34)
	backing.BackgroundTransparency=.12
	backing.BorderSizePixel=0
	backing.Parent=board
	local corners=Instance.new("UICorner")
	corners.CornerRadius=UDim.new(0,6)
	corners.Parent=backing
	local text=Instance.new("TextLabel")
	text.Size=UDim2.new(1,0,1,-3)
	text.Font=Enum.Font.GothamBold
	text.TextSize=12
	text.TextColor3=COLOR_DOWN
	text.BackgroundTransparency=1
	text.Text=""
	text.Parent=backing
	local bar=Instance.new("Frame")
	bar.AnchorPoint=Vector2.new(0,1)
	bar.Position=UDim2.new(0,5,1,-3)
	bar.Size=UDim2.fromOffset(0,2)
	bar.BorderSizePixel=0
	bar.BackgroundColor3=COLOR_HELP
	bar.Parent=backing
	board.Parent=gui
	return {board=board,text=text,bar=bar}
end

local function joints(character)
	local out={}
	for i,names in ipairs(JOINTS) do
		for _,name in ipairs(names) do
			local node=character:FindFirstChild(name,true)
			if node and node:IsA("Motor6D") then out[i]={motor=node}; break end
		end
	end
	return out
end

local function release(state)
	if state.marker then state.marker.board:Destroy() end
	for _,joint in pairs(state.joints) do
		local motor=joint.motor
		-- Don't wipe the Animator's current or resumed frame.
		if motor.Parent and joint.override and motor.Transform==joint.override then
			motor.Transform=joint.native
		end
	end
end

return function(gui,player)
	local cache={}
	local fr=string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local refreshAge=.12
	local connection
	connection=RunService.PreSimulation:Connect(function(dt)
		if not gui.Parent then
			connection:Disconnect()
			for _,state in pairs(cache) do release(state) end
			table.clear(cache)
			return
		end
		refreshAge+=dt
		local now=workspace:GetServerTimeNow()
		local reduced=GuiService.ReducedMotionEnabled
		if refreshAge>=.12 then
			refreshAge=0
			local seen={}
			local camera=workspace.CurrentCamera
			local watching=camera and player:GetAttribute("IYSurvivalMember")==true
				and workspace:GetAttribute("NeonMatchPhase")=="LIVE"
			if watching then
				for _,other in ipairs(Players:GetPlayers()) do
					local char=other.Character
					local root=char and char:FindFirstChild("HumanoidRootPart")
					local hum=char and char:FindFirstChildOfClass("Humanoid")
					local down=char and char:GetAttribute("IYSurvivalDowned")==true
					local untilDown=other:GetAttribute("IYSurvivalDownUntil")
					local helpUntil=char and char:GetAttribute("TZRescueHelpUntil")
					local receiving=down and View.active(now,helpUntil)
					local helping=char and View.active(now,char:GetAttribute("TZRescueWorkingUntil"))
					local activeDown=down and type(untilDown)=="number" and untilDown>now
					if other~=player and other:GetAttribute("IYSurvivalMember")==true and root and hum
						and hum.Health>0 and (activeDown or helping)
						and (camera.CFrame.Position-root.Position).Magnitude<=View.DISTANCE then
						seen[char]=true
						local state=cache[char]
						if not state or state.root~=root then
							if state then release(state) end
							state={root=root,joints=joints(char),strength=0}
							cache[char]=state
						end
						state.down,state.receiving,state.helping=activeDown,receiving,helping
						if activeDown then
							local marker=state.marker or makeMarker(gui,root)
							state.marker=marker
							local s=math.ceil(untilDown-now)
							marker.text.Text=receiving and (fr and "SECOURS EN COURS" or "REVIVING")
								or (fr and "À TERRE · %ds" or "DOWN · %ds"):format(s)
							marker.text.TextColor3=receiving and COLOR_HELP or COLOR_DOWN
							marker.bar.Visible=receiving and not reduced
							if marker.bar.Visible then
								marker.bar.Size=UDim2.fromOffset(118*View.progress(now,helpUntil,Plan.RESCUE_HOLD),2)
							end
						elseif state.marker then state.marker.board:Destroy(); state.marker=nil end
					end
				end
			end
			for char,state in pairs(cache) do
				if not seen[char] then release(state); cache[char]=nil end
			end
		end
		for char,state in pairs(cache) do
			if not char.Parent then
				release(state); cache[char]=nil
				continue
			end
			local head,lp,lr,rp,rr=View.pose(state.down,state.receiving,state.helping)
			if head then
				state.strength=reduced and 1 or math.min(1,state.strength+dt*9)
				local goals={CFrame.Angles(head,0,0),CFrame.Angles(lp,0,lr),CFrame.Angles(rp,0,rr)}
				for i,j in pairs(state.joints) do
					local motor=j.motor
					if motor.Parent then
						local current=motor.Transform
						if not j.override or current~=j.override then j.native=current end
						local nextPose=j.native:Lerp(goals[i],state.strength)
						motor.Transform=nextPose
						j.override=motor.Transform
					end
				end
			end
		end
	end)
end
