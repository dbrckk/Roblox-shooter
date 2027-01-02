-- A single native camera subject while waiting. No controls or combat
-- remotes are used; return the camera to the player's next living rig.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Watch=require(ReplicatedStorage:WaitForChild("Shared").SurvivalWatchPlan)

local function living(operator)
	if operator:GetAttribute("IYSurvivalDeploying")==true then return nil end
	local char=operator.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health>0 and hum or nil
end

return function(gui,player,setPresentation)
	local playerGui=player:WaitForChild("PlayerGui")
	local fr=string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local tray=Instance.new("TextButton")
	tray.Name="SurvivalWatchAlly"
	tray.AnchorPoint=Vector2.new(.5,0)
	tray.Position=UDim2.new(.5,0,0,84)
	tray.Size=UDim2.fromOffset(238,44)
	tray.BackgroundColor3=Color3.fromRGB(25,42,45)
	tray.TextColor3=Color3.fromRGB(222,248,235)
	tray.Font,tray.TextSize=Enum.Font.GothamBold,12
	tray.TextWrapped=true
	tray.ZIndex=14
	tray.Visible=false
	tray.Parent=gui
	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,7)
	corner.Parent=tray

	local watching=false
	local currentId,subject,ownedCamera,previousSubject
	local cycle=false
	tray.Activated:Connect(function()
		if watching and tray.Active then cycle=true end
	end)

	local function disownCamera(myHum)
		if ownedCamera and ownedCamera.Parent and ownedCamera.CameraType==Enum.CameraType.Custom
			and ownedCamera.CameraSubject==subject then
			local restore=myHum or (previousSubject and previousSubject.Parent and previousSubject)
			if restore then ownedCamera.CameraSubject=restore end
		end
		ownedCamera,previousSubject,subject=nil,nil,nil
	end

	local function present(value)
		if watching==value then return end
		watching=value
		playerGui:SetAttribute("TZSurvivalWatching",value and true or nil)
		playerGui:SetAttribute("IronYardSpectating",value)
		setPresentation(value)
	end

	task.spawn(function()
		while tray.Parent do
			local stage=workspace:GetAttribute("IYSurvivalStage")
			local myHum=living(player)
			local on=Watch.watching(stage,myHum~=nil)
			local camera=workspace.CurrentCamera
			if not on then
				if ownedCamera then disownCamera(myHum) end
				present(false)
				tray.Visible=false
				cycle,currentId=false,nil
			else
				present(true)
				local candidates={}
				for _,ally in ipairs(Players:GetPlayers()) do
					if ally~=player and ally:GetAttribute("IYSurvivalMember")==true then
						local hum=living(ally)
						if hum and ally.Character:GetAttribute("IYSurvivalDowned")~=true then
							table.insert(candidates,{id=ally.UserId,humanoid=hum,name=ally.DisplayName})
						end
					end
				end
				local target=Watch.choose(candidates,currentId,cycle)
				cycle=false
				if ownedCamera~=camera or not target or (camera and camera.CameraType~=Enum.CameraType.Custom) then
					disownCamera(nil)
				end
				if target and camera and camera.CameraType==Enum.CameraType.Custom then
					if not ownedCamera then
						ownedCamera,previousSubject=camera,camera.CameraSubject
					end
					if camera.CameraSubject~=target.humanoid then camera.CameraSubject=target.humanoid end
					currentId,subject=target.id,target.humanoid
					local name=target.name:gsub("%c","")
					local cap=utf8.offset(name,19)
					if cap then name=name:sub(1,cap-1).."…" end
					local many=#candidates>1
					tray.Text=(fr and "SUIVI : " or "WATCHING: ")..name
						..(many and (fr and "\nToucher : équipier suivant ›" or "\nTap: next teammate ›") or "")
					tray.Active,tray.Selectable,tray.AutoButtonColor=many,many,many
					tray.Visible=true
				else
					tray.Visible=false
				end
			end
			task.wait(on and .14 or .24)
		end
		disownCamera(living(player))
		present(false)
	end)
end
