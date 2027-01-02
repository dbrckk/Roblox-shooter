local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalDefensePlan)
local Signs=require(script.Parent.SurvivalWayfinding)
local Defense={}
local slots={}
local deadline=0
local lureRay
local SUPPORT=Color3.fromRGB(143,226,174)
local LURE=Color3.fromRGB(246,180,90)
local live,powered=false,false
local DARK=Color3.fromRGB(28,38,44)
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
-- Short approaches, not a promise of a navigation route across the map.
local APPROACHES={{0,1},{0,-1},{1,0},{-1,0}}
local function floorAt(point,ray)
	local hit=workspace:Raycast(point+Vector3.new(0,1,0),Vector3.new(0,-2,0),ray)
	return hit and hit.Instance.Name=="TERMINAL / floor" and math.abs(hit.Position.Y)<.03
end
local function approachClear(center,out,side,ray,bounds)
	local mid=center+out*8.9+Vector3.new(0,2.4,0)
	if #workspace:GetPartBoundsInBox(CFrame.lookAt(mid,mid-out),Vector3.new(3.6,4.7,18.2),bounds)>0 then
		return false
	end
	for _,depth in ipairs({4,12,17}) do
		for _,width in ipairs({-1.6,1.6}) do
			if not floorAt(center+out*depth+side*width,ray) then return false end
		end
	end
	return true
end
local function markApproaches(assembly,center,ray,bounds)
	local marks,count={},0
	for _,axis in ipairs(APPROACHES) do
		local out=Vector3.new(axis[1],0,axis[2])
		local side=Vector3.new(-axis[2],0,axis[1])
		if approachClear(center,out,side,ray,bounds) then
			for _,depth in ipairs({12.5,16.3}) do
				local tip=center+out*depth+Vector3.new(0,.067,0)
				for _,sign in ipairs({-1,1}) do
					local tail=tip+out*1.03+side*sign*.85
					local mark=piece(assembly,"Defense approach chevron",Vector3.new(.23,.018,1.33),
						CFrame.lookAt((tip+tail)*.5,tip),IDLE)
					mark.Material=Enum.Material.SmoothPlastic
					marks[#marks+1]=mark
				end
			end
			count+=1
			if count==2 then break end
		end
	end
	assembly:SetAttribute("TZDefenseApproaches",count)
	return marks
end

local function display(slot,state,refresh)
	local duration=Plan.duration(slot.lure,slot.support,powered)
	if slot.visible==state and not refresh then return end
	slot.visible=state
	slot.assembly:SetAttribute("TZDefenseState",state)
	slot.prompt.Enabled=state=="READY"
	slot.readout(state=="ACTIVE" and (slot.support and "ARMURE DISTRIBUÉE / ARMOR GRANTED"
		or slot.lure and "LEURRE ACTIF / LURE ACTIVE" or "GIVRE ACTIF / FROST ACTIVE")
		or state=="READY" and (slot.support and "+18 ARMURE / ARMOR · 1/VAGUE" or ("PRÊT / READY · %d s"):format(duration))
		or state=="SPENT" and "RECHARGE / NEXT WAVE" or "HORS VAGUE / BETWEEN WAVES")
	for _,mark in ipairs(slot.ring) do
		mark.Color=state=="ACTIVE" and slot.accent or state=="READY" and WHITE or IDLE
		mark.Material=state=="ACTIVE" and Enum.Material.Neon or Enum.Material.Metal
	end
	for _,mark in ipairs(slot.approaches) do
		mark.Color=(state=="ACTIVE" or state=="READY") and slot.accent or IDLE
	end
	for _,lens in ipairs(slot.lenses) do
		lens.Color=(state=="ACTIVE" or state=="READY") and slot.accent or IDLE
		lens.Material=state=="ACTIVE" and Enum.Material.Neon or Enum.Material.Metal
	end
end

function Defense.setPowered(on)
	if powered==on then return end
	powered=on
	for _,slot in ipairs(slots) do
		if not slot.support then
			slot.assembly:SetAttribute("TZDefenseDuration",Plan.duration(slot.lure,false,powered))
			if slot.visible=="READY" then display(slot,"READY",true) end
		end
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
		if not slot.lure and not slot.support and Plan.active(slot.field,now) then
			local delta=position-slot.center
			if Plan.contains(delta.X,delta.Y,delta.Z) then
				return Plan.speed(spec.speed,speed,true,false),slot.field.untilTime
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
				if delta.X==0 and delta.Z==0 then return position,slot.field.untilTime end
				local direction=target-position
				local feet=Vector3.new(0,.5-delta.Y,0)
				if not workspace:Raycast(position,direction,lureRay)
					and not workspace:Raycast(position+feet,direction,lureRay) then
					return action=="HOLD" and position or target,slot.field.untilTime
				end
			end
		end
	end
	return nil
end

local function armorOffers(center,team,capacity)
	local offers={}
	local origin=center+Vector3.new(0,1.55,0)
	for _,member in ipairs(team()) do
		local player,position=member.player,member.root.Position
		local delta=position-center
		local armor=player:GetAttribute("IYSurvivalArmor") or 0
		local gain=Plan.supportGain(armor,capacity,delta.X,delta.Y,delta.Z)
		if gain>0 and not workspace:Raycast(origin,position-origin,lureRay) then
			offers[#offers+1]={player=player,after=armor+gain,gain=gain}
		end
	end
	return offers
end

local function shareActivation(player,center,team,code,untilTime)
	local cue=Plan.squadNotice(code,untilTime)
	if not cue then return end
	local origin=center+Vector3.new(0,1.55,0)
	for _,member in ipairs(team()) do
		if member.player~=player then
			local position=member.root.Position
			local delta=position-center
			if Plan.squadReach(delta.X,delta.Y,delta.Z)
				and not workspace:Raycast(origin,position-origin,lureRay) then
				member.player:SetAttribute(Plan.SQUAD_NOTICE_ATTRIBUTE,cue)
			end
		end
	end
end

local function buildSlot(group,zone,center,valid,team,armorCapacity,ray,bounds,note)
	local accent=zone.support and SUPPORT or zone.lure and LURE or ICE
	local title=zone.support and "BALISE D’ARMURE / ARMOR BEACON" or zone.lure and "LEURRE / LURE" or "CHAMP GIVRANT / FROST FIELD"
	local assembly=Instance.new("Folder")
	assembly.Name=zone.code..(zone.support and " / armor beacon" or zone.lure and " / lure station" or " / frost station")
	assembly.Parent=group
	local base=piece(assembly,"Defense plinth",Vector3.new(2.4,.33,1.8),CFrame.new(center+Vector3.new(0,.165,0)),STEEL)
	local mast=piece(assembly,"Defense pillar",Vector3.new(1.48,2.25,1.24),base.CFrame*CFrame.new(0,1.25,0),STEEL)
	local cap=piece(assembly,"Defense emblem",Vector3.new(2.12,.34,1.48),mast.CFrame*CFrame.new(0,1.2,0),accent)
	-- Three silhouettes, readable without color. The mantle and prompt stay put.
	local lenses={}
	local function detail(name,x,y,z,w,h,d,color)
		return piece(assembly,name,Vector3.new(w,h,d),mast.CFrame*CFrame.new(x,y,z),color)
	end
	local function lens(x,y,z,w,h,d)
		lenses[#lenses+1]=detail("Defense status lens",x,y,z,w,h,d,accent)
	end
	if zone.support then
		detail("Armor magazine",0,-.07,0,2.52,1.12,1.54,DARK)
		for i=1,3 do
			local y=-.60+i*.27
			detail("Armor cartridge",0,y,0,2.68,.17,1.70,STEEL)
			lens(0,y,-.87,1.46,.092,.055)
			lens(0,y,.87,1.46,.092,.055)
		end
		detail("Armor handle",0,.66,0,1.47,.15,1.60,STEEL)
	elseif zone.lure then
		for _,side in ipairs({-1,1}) do
			detail("Lure resonator",side*1.08,.44,0,.60,1.22,1.16,DARK)
			detail("Lure resonator guard",side*1.08,1.06,0,.75,.18,1.28,STEEL)
			for _,face in ipairs({-1,1}) do
				lens(side*1.08,.59,face*.60,.29,.49,.055)
			end
		end
		detail("Lure bridge",0,.81,0,2.38,.22,.82,STEEL)
	else
		for _,side in ipairs({-1,1}) do
			detail("Cryo upright",side*.92,.17,0,.32,1.84,1.14,DARK)
			detail("Cryo intake fin",side*1.13,-.45,0,.46,.32,1.25,STEEL)
			lens(side*.92,.27,-.595,.13,1.24,.055)
			lens(side*.92,.27,.595,.13,1.24,.055)
		end
		detail("Cryo cross collar",0,.83,0,2.30,.16,.84,STEEL)
	end
	for _,side in ipairs({-1,1}) do
		lens(side*1.07,1.2,0,.055,.12,.89)
	end
	local board=piece(assembly,"Defense placard",Vector3.new(5.5,2.0,.22),
		cap.CFrame*CFrame.new(0,1.12,0),STEEL)
	local readout=Signs.plate(board,zone.code.." · "..zone.fr.." / "..zone.en,title,"",accent)
	local ring={}
	local count=zone.support and 8 or zone.lure and 4 or 12
	for i=0,count-1 do
		local a=i*2*math.pi/count
		local radial=Vector3.new(math.sin(a),0,math.cos(a))
		local point=center+radial*(zone.support and Plan.SUPPORT_RADIUS-.23 or zone.lure and 3.8 or Plan.RADIUS-.23)+Vector3.new(0,.035,0)
		ring[#ring+1]=piece(assembly,"Defense perimeter",Vector3.new(3.2,.03,.20),
			CFrame.lookAt(point,point+radial),IDLE)
	end
	local prompt=Instance.new("ProximityPrompt")
	prompt.Name,prompt.ObjectText=zone.support and "ArmorDefense" or zone.lure and "LureDefense" or "FrostDefense",title
	prompt.ActionText=zone.support and "Partager l’armure / Share armor"
		or zone.lure and "Détourner / Distract" or "Ralentir / Slow"
	prompt.MaxActivationDistance,prompt.HoldDuration,prompt.RequiresLineOfSight=8,Plan.ACTIVATION,true
	prompt.Parent=mast
	local approaches=markApproaches(assembly,center,ray,bounds)
	local slot={approaches=approaches,center=center,field=Plan.new(),ring=ring,lenses=lenses,readout=readout,prompt=prompt,lure=zone.lure,assembly=assembly,code=zone.code,support=zone.support,accent=accent}
	if not slot.support then
		assembly:SetAttribute("TZDefenseDuration",Plan.duration(slot.lure,false,powered))
	end
	slots[#slots+1]=slot
	display(slot,"OFF")
	local lastEmpty=setmetatable({}, {__mode="k"})
	prompt.Triggered:Connect(function(player)
		if not live or not prompt.Enabled or not valid(player,mast) then return end
		local now=workspace:GetServerTimeNow()
		local field=slot.field
		if field.used or now>=deadline then return end
		local offers=zone.support and armorOffers(center,team,armorCapacity)
		local receiptEnds=math.min(now+3,deadline)
		if offers and #offers==0 then
			if now-(lastEmpty[player] or -math.huge)>=1 then
				lastEmpty[player]=now
				player:SetAttribute(Plan.NOTICE_ATTRIBUTE,Plan.notice("EMPTY",receiptEnds))
			end
			return
		end
		local duration=Plan.duration(zone.lure,zone.support,powered)
		if not Plan.activate(field,now,deadline,true,duration) then return end
		if note then note(player,"defenses",1) end
		if offers then
			local armorShared=0
			local gotArmor=false
			for _,offer in ipairs(offers) do
				offer.player:SetAttribute("IYSurvivalArmor",offer.after)
				offer.player:SetAttribute(Plan.NOTICE_ATTRIBUTE,Plan.notice("ARMOR",receiptEnds,offer.gain))
				gotArmor=gotArmor or offer.player==player
				armorShared+=offer.gain
			end
			if note then note(player,"beaconArmor",armorShared) end
			if not gotArmor then
				player:SetAttribute(Plan.NOTICE_ATTRIBUTE,Plan.notice("TEAM",receiptEnds,#offers))
			end
		else
			player:SetAttribute(Plan.NOTICE_ATTRIBUTE,Plan.notice(zone.lure and "LURE" or "FROST",field.untilTime))
			shareActivation(player,center,team,zone.code,field.untilTime)
		end
		display(slot,"ACTIVE")
		task.delay(field.untilTime-now,function()
			if live and slot.field==field then display(slot,"SPENT") end
		end)
	end)
end

function Defense.build(arena,valid,team,armorCapacity,note)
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
			local width=zone.support and Plan.SUPPORT_RADIUS*2 or zone.lure and 9 or Plan.RADIUS*2
			if floorAt(center,ray)
				and #workspace:GetPartBoundsInBox(CFrame.new(center+Vector3.new(0,3.55,0)),
					Vector3.new(width,7,width),bounds)==0 then
				buildSlot(group,zone,center,valid,team,armorCapacity,ray,bounds,note)
				break
			end
		end
	end
	local frost,lures,support=0,0,0
	local mounted={}
	for _,slot in ipairs(slots) do
		if slot.support then support+=1 elseif slot.lure then lures+=1 else frost+=1 end
		mounted[#mounted+1]={code=slot.code,x=slot.center.X,z=slot.center.Z,
			lure=slot.lure==true,support=slot.support==true,assembly=slot.assembly}
	end
	group:SetAttribute("TZDefenseStations",frost)
	group:SetAttribute("TZLureStations",lures)
	group:SetAttribute("TZSupportStations",support)
	return mounted
end

return Defense
