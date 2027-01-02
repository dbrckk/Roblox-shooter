-- Local service-lane paint, only over real exposed floor on either side
-- of the powered threshold. No new physical geometry or gate animation.
local GuiService=game:GetService("GuiService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout=require(Shared.SurvivalGatePlan)
local View=require(Shared.SurvivalGridView)
local ACTIVE=Color3.fromRGB(105,230,207)
local center=Vector3.new(Layout.X,0,Layout.Z)

local function make(arena)
	local group=Instance.new("Folder")
	group.Name="TZLocalNorthLane"
	local ray=RaycastParams.new()
	ray.FilterType=Enum.RaycastFilterType.Include
	local base=workspace:FindFirstChild("Baseplate")
	ray.FilterDescendantsInstances=base and {arena,base} or {arena}
	ray.RespectCanCollide,ray.IgnoreWater=true,true
	local rungs={}
	for i=1,View.RUNGS do
		rungs[i]={}
		for _,side in ipairs({-1,1}) do
			for _,edge in ipairs({-1,1}) do
				local x=Layout.X+edge*(Layout.WIDTH/2-.62)
				local z=Layout.Z+side*(Layout.THICKNESS/2+1.1+(i-1)*2.1)
				local hit=workspace:Raycast(Vector3.new(x,2.1,z),Vector3.new(0,-2.8,0),ray)
				if hit and hit.Normal.Y>.96 and math.abs(hit.Position.Y)<.65 then
					local tile=Instance.new("Part")
					tile.Name="Powered route inlay"
					tile.Size=Vector3.new(.23,.05,1.36)
					tile.Position=hit.Position+Vector3.new(0,View.LIFT,0)
					tile.Material,tile.Color=Enum.Material.Neon,ACTIVE
					tile.Transparency=1
					tile.Anchored,tile.CanCollide,tile.CanTouch,tile.CanQuery,tile.CastShadow=true,false,false,false,false
					tile.Parent=group
					table.insert(rungs[i],tile)
				end
			end
		end
	end
	group.Parent=arena
	return {group=group,rungs=rungs}
end

return function(gui,player)
	local rig,arena,retryAt=nil,nil,0
	local function clear()
		if rig then rig.group:Destroy(); rig=nil end
		arena,retryAt=nil,0
	end
	task.spawn(function()
		while gui.Parent do
			local now=workspace:GetServerTimeNow()
			local mask=workspace:GetAttribute("IYSurvivalRelayMask")
			local stage=workspace:GetAttribute("IYSurvivalStage")
			local cam=workspace.CurrentCamera
			local level=workspace:FindFirstChild("NeonStrikeArena")
			local relevant=level and cam and (cam.CFrame.Position-center).Magnitude<=View.DISTANCE
				and player:GetAttribute("IYSurvivalMember")==true and (stage=="WAVE" or stage=="PREPARE" or stage=="EXTRACT")
				and View.powered(mask,workspace:GetAttribute("IYSurvivalGatePresent"),workspace:GetAttribute("IYSurvivalGateOpen"))
			if not relevant then
				clear()
			else
				if arena~=level then clear(); arena=level end
				if not rig and now>=retryAt then
					rig=make(level)
					-- An arena may have streamed in before its floor.
					if not rig.group:FindFirstChildWhichIsA("BasePart") then rig.group:Destroy(); rig=nil; retryAt=now+1.2 end
				end
				if rig then
					local _,_,age=View.decode(workspace:GetAttribute("TZGridPulse"),mask,now)
					local lit=View.rungs(age,GuiService.ReducedMotionEnabled)
					if rig.lit~=lit then
						rig.lit=lit
						for i,tiles in ipairs(rig.rungs) do
							for _,tile in ipairs(tiles) do tile.Transparency=i<=lit and .35 or 1 end
						end
					end
				end
			end
			task.wait(rig and .12 or .32)
		end
		clear()
	end)
end
