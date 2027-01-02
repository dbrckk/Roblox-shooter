local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalDefensePlan)
local Signs=require(script.Parent.SurvivalWayfinding)
local Defense={}
local slots={}
local deadline=0
local lureRay
local LURE=Color3.fromRGB(246,180,90)
local live=false
local STEEL=Color3.fromRGB(57,73,82)
local WHITE=Color3.fromRGB(174,217,235)
local ICE=Color3.fromRGB(125,215,254)
local IDLE=Color3.fromRGB(84,108,122)

local function piece(group,name,size,cf,tint)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,tint,Enum.Material.Metal
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p:SetAttribute("NeonArtTier","Core")
	p.Parent=group
	return p
end
local function display(slot,state)
	if slot.visible==state then return end
	slot.visible=state
	slot.assembly:SetAttribute("TZDefenseState",state)
	slot.prompt.Enabled=state=="READY"
	slot.readout(state=="ACTIVE" and (slot.lure and "LEURRE ACTIF / LURE ACTIVE" or "GIVRE ACTIF / FROST ACTIVE")
		or state=="READY" and "PRÊT · 1/VAGUE / READY · 1/WAVE"
		or state=="SPENT" and "RECHARGE / NEXT WAVE" or "HORS VAGUE / BETWEEN WAVES")
	for _,mark in ipairs(slot.ring) do
		mark.Color=state=="ACTIVE" and (slot.lure and LURE or ICE) or state=="READY" and WHITE or IDLE
		mark.Material=state=="ACTIVE" and Enum.Material.Neon or Enum.Material.Metal
	end
end

function Defense.phase(waveLive,endsAt)
	live,deadline=waveLive,waveLive and endsAt or 0
	for _,slot in ipairs(slots) do
		-- Replace the token so an old expiry cannot touch a new wave.
		slot.field=Plan.new()
		display(slot,live and "READY" or "OFF")
	end
end

function Defense.speed(spec,position,now,speed)
	if not live or now>=deadline or spec.shockwave or spec.fracture then return speed end
	for _,slot in ipairs(slots) do
		if not slot.lure and Plan.active(slot.field,now) then
			local delta=position-slot.center
			if Plan.contains(delta.X,delta.Y,delta.Z) then
				return Plan.speed(spec.speed,speed,true,false)
			end
		end
	end
	return speed
end

-- Only pull ordinary infected on the same level with clear foot and body paths.
-- Never cancel an attack already telegraphed, change damage, or affect bosses.
function Defense.distraction(spec,position,now,windup)
	if not live or now>=deadline or not lureRay then return nil end
	for _,slot in ipairs(slots) do
		if slot.lure and Plan.active(slot.field,now) then
			local delta=position-slot.center
			local action=Plan.lureAction(spec,windup,delta.X,delta.Y,delta.Z)
			if action then
				local target=slot.center+Vector3.new(0,delta.Y,0)
				if delta.X==0 and delta.Z==0 then return position end
				local direction=target-position
				local feet=Vector3.new(0,.5-delta.Y,0)
				if not workspace:Raycast(position,direction,lureRay)
					and not workspace:Raycast(position+feet,direction,lureRay) then
					return action=="HOLD" and position or target
				end
			end
		end
	end
	return nil
end

local function buildSlot(group,zone,center,valid)
	local accent=zone.lure and LURE or ICE
	local title=zone.lure and "LEURRE / LURE" or "CHAMP GIVRANT / FROST FIELD"
	local assembly=Instance.new("Folder")
	assembly.Name=zone.code..(zone.lure and " / lure station" or " / frost station")
	assembly.Parent=group
	local base=piece(assembly,"Defense plinth",Vector3.new(2.4,.33,1.8),CFrame.new(center+Vector3.new(0,.165,0)),STEEL)
	local mast=piece(assembly,"Defense pillar",Vector3.new(1.48,2.25,1.24),base.CFrame*CFrame.new(0,1.25,0),STEEL)
	local cap=piece(assembly,"Defense emblem",Vector3.new(2.12,.34,1.48),mast.CFrame*CFrame.new(0,1.2,0),accent)
	if zone.lure then
		for _,side in ipairs({-1,1}) do
			piece(assembly,"Lure resonator",Vector3.new(.23,1.08,.72),
				mast.CFrame*CFrame.new(side*.97,.42,0),accent)
		end
		piece(assembly,"Lure housing grille",Vector3.new(1.02,.52,.18),
			mast.CFrame*CFrame.new(0,.15,-.67),accent)
	end
	local board=piece(assembly,"Defense placard",Vector3.new(5.5,2.0,.22),
		cap.CFrame*CFrame.new(0,1.12,0),STEEL)
	local readout=Signs.plate(board,zone.code.." · "..zone.fr.." / "..zone.en,title,"",accent)
	local ring={}
	local count=zone.lure and 4 or 12
	for i=0,count-1 do
		local a=i*2*math.pi/count
		local radial=Vector3.new(math.sin(a),0,math.cos(a))
		local point=center+radial*(zone.lure and 3.8 or Plan.RADIUS-.23)+Vector3.new(0,.035,0)
		ring[#ring+1]=piece(assembly,"Defense perimeter",Vector3.new(3.2,.03,.20),
			CFrame.lookAt(point,point+radial),IDLE)
	end
	local prompt=Instance.new("ProximityPrompt")
	prompt.Name,prompt.ObjectText=zone.lure and "LureDefense" or "FrostDefense",title
	prompt.ActionText="Activer / Activate"
	prompt.MaxActivationDistance,prompt.HoldDuration,prompt.RequiresLineOfSight=8,Plan.ACTIVATION,true
	prompt.Parent=mast
	local slot={center=center,field=Plan.new(),ring=ring,readout=readout,prompt=prompt,lure=zone.lure,assembly=assembly,code=zone.code}
	slots[#slots+1]=slot
	display(slot,"OFF")
	prompt.Triggered:Connect(function(player)
		if not live or not prompt.Enabled or not valid(player,mast) then return end
		local now=workspace:GetServerTimeNow()
		local field=slot.field
		if not Plan.activate(field,now,deadline,true,zone.lure and Plan.LURE_DURATION or nil) then return end
		display(slot,"ACTIVE")
		task.delay(field.untilTime-now,function()
			if live and slot.field==field then display(slot,"SPENT") end
		end)
	end)
end

function Defense.build(arena,valid)
	if not arena then return {} end
	local group=Instance.new("Folder")
	group.Name="TERMINAL ZÉRO / frost defenses"
	group.Parent=arena
	local ray=RaycastParams.new()
	ray.FilterType,ray.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	ray.RespectCanCollide,ray.IgnoreWater=true,true
	lureRay=ray
	local bounds=OverlapParams.new()
	bounds.FilterType,bounds.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	bounds.RespectCanCollide,bounds.MaxParts=true,1
	for _,zone in ipairs(Plan.ZONES) do
		for _,spot in ipairs(zone.spots) do
			local center=Vector3.new(spot[1],0,spot[2])
			local hit=workspace:Raycast(center+Vector3.new(0,1,0),Vector3.new(0,-2,0),ray)
			local width=zone.lure and 9 or Plan.RADIUS*2
			if hit and hit.Instance.Name=="TERMINAL / floor" and math.abs(hit.Position.Y)<.03
				and #workspace:GetPartBoundsInBox(CFrame.new(center+Vector3.new(0,3.55,0)),
					Vector3.new(width,7,width),bounds)==0 then
				buildSlot(group,zone,center,valid)
				break
			end
		end
	end
	local frost,lures=0,0
	local mounted={}
	for _,slot in ipairs(slots) do
		if slot.lure then lures+=1 else frost+=1 end
		mounted[#mounted+1]={code=slot.code,x=slot.center.X,z=slot.center.Z,
			lure=slot.lure==true,assembly=slot.assembly}
	end
	group:SetAttribute("TZDefenseStations",frost)
	group:SetAttribute("TZLureStations",lures)
	return mounted
end

return Defense
