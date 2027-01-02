-- Local perimeter and timed beacon. Passive visuals never change the zone.
local GuiService=game:GetService("GuiService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalPlan)
local View=require(Shared.SurvivalEvacView)
local COLOR={
	OPEN=Color3.fromRGB(255,195,103), LATE=Color3.fromRGB(161,170,174), ARMED=Color3.fromRGB(116,239,209),
	HOLD=Color3.fromRGB(201,255,236), CONFIRMED=Color3.fromRGB(168,255,199),
}
local LABEL={
	OPEN={"BALISE À ACTIVER","ACTIVATE BEACON"},
	LATE={"TROP TARD POUR ARMER","TOO LATE TO ARM"},
	ARMED={"BALISE ARMÉE","BEACON ARMED"},
	HOLD={"RESTEZ DANS LE CERCLE","HOLD IN THE ZONE"},
	CONFIRMED={"DÉPART CONFIRMÉ","EXTRACTION CONFIRMED"},
}

local function make(pad,gui)
	local folder=Instance.new("Folder")
	folder.Name="TZLocalEvacPerimeter"
	local segments={}
	for i=1,View.STEPS do
		local angle=2*math.pi*(i-1)/View.STEPS
		local radial=Vector3.new(math.sin(angle),0,math.cos(angle))
		local point=pad.Position+radial*(Plan.EVACUATION_RADIUS-.52)+Vector3.new(0,.045,0)
		local part=Instance.new("Part")
		part.Name="Evac segment"
		part.Size=Vector3.new(3.1,.07,.29)
		part.CFrame=CFrame.lookAt(point,point+radial)
		part.Material=Enum.Material.Neon
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		part.Transparency=1
		part.Parent=folder
		segments[i]=part
	end
	folder.Parent=pad
	local board=Instance.new("BillboardGui")
	board.Name="TZEvacStatus"
	board.Adornee=pad
	board.MaxDistance=View.DISTANCE
	board.AlwaysOnTop=false
	board.Size=UDim2.fromOffset(180,43)
	board.StudsOffsetWorldSpace=Vector3.new(0,5.1,0)
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundColor3=Color3.fromRGB(14,29,33)
	label.BackgroundTransparency=.12
	label.TextColor3=COLOR.ARMED
	label.TextSize=12
	label.Font=Enum.Font.GothamBold
	label.TextWrapped=true
	label.Text=""
	label.Parent=board
	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,7)
	corner.Parent=label
	board.Parent=gui
	return {folder=folder,board=board,label=label,segments=segments,pad=pad}
end

return function(gui,player)
	local fr=string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local rig
	local function clear()
		if rig then rig.folder:Destroy(); rig.board:Destroy(); rig=nil end
	end
	task.spawn(function()
		while gui.Parent do
			local now=workspace:GetServerTimeNow()
			local stage=workspace:GetAttribute("IYSurvivalStage")
			local armed=workspace:GetAttribute("IYSurvivalEvacArmed")==true
			local hold=workspace:GetAttribute("IYSurvivalEvacHoldUntil")
			local confirmed=workspace:GetAttribute("TZEvacConfirmedAt")
			local state=View.state(stage,armed,hold,confirmed,now,
				workspace:GetAttribute("IYSurvivalDeadline"),Plan.EVACUATION_HOLD)
			local cam=workspace.CurrentCamera
			local pad=state~="OFF" and workspace:FindFirstChild("Survival extraction zone")
			if not cam or not pad or not pad:IsA("BasePart")
				or (cam.CFrame.Position-pad.Position).Magnitude>View.DISTANCE
				or player:GetAttribute("IYSurvivalMember")~=true then
				clear()
			else
				if not rig or rig.pad~=pad then clear(); rig=make(pad,gui) end
				local reduced=GuiService.ReducedMotionEnabled
				local ready=workspace:GetAttribute("IYSurvivalEvacReady") or 0
				local total=workspace:GetAttribute("IYSurvivalEvacTotal") or 0
				local lit=View.segments(state,ready,total,hold,now,Plan.EVACUATION_HOLD,reduced)
				if rig.state~=state or rig.lit~=lit then
					for i,part in ipairs(rig.segments) do
						part.Transparency=state=="LATE" and .91 or i<=lit and .12 or state=="OPEN" and (i%3==1 and .39 or .88) or .80
						part.Color=COLOR[state]
					end
					rig.label.TextColor3=COLOR[state]
					rig.lit,rig.state=lit,state
				end
				local caption=LABEL[state][fr and 1 or 2]
				if state=="ARMED" then
					caption..=("\n%d/%d %s"):format(ready,total,fr and "DANS LA ZONE" or "IN ZONE")
				elseif state=="HOLD" and not reduced then
					caption..=hold>now and ("\n%.1fs"):format(math.ceil((hold-now)*10)/10)
						or (fr and "\nCONFIRMATION…" or "\nCONFIRMING…")
				end
				if rig.label.Text~=caption then rig.label.Text=caption end
			end
			task.wait(rig and .12 or .30)
		end
		clear()
	end)
end
