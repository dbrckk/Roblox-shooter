-- Complete the survival route using native geometry and the same visual-language kit.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalMapPlan)
local Plates=require(script.Parent.SurvivalWayfinding)
local WorldPbr=require(script.Parent.WorldPbrMaterials)
local Art={}
local COLOR={AMBER=Color3.fromRGB(228,178,92),BLUE=Color3.fromRGB(102,186,213)}
local STEEL=Color3.fromRGB(42,61,67)
local MID=Color3.fromRGB(69,91,97)
local GLOW=Color3.fromRGB(125,215,196)

local function piece(group,name,size,pos,material,color,solid)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Position,p.Material,p.Color=name,size,pos,material,color
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,solid,solid,false,solid
	p.Parent=group
	return p
end
local smooth,metal=Enum.Material.SmoothPlastic,Enum.Material.Metal
local function overlapsExisting(arena,a)
	local params=OverlapParams.new()
	params.FilterType,params.FilterDescendantsInstances=Enum.RaycastFilterType.Include,{arena}
	params.RespectCanCollide=true
	local size=Vector3.new(a.w+.18,a.h-.23,a.d+.18)
	for _,item in ipairs(workspace:GetPartBoundsInBox(CFrame.new(a.x,a.h/2+.24,a.z),size,params)) do
		if item.CanCollide then return true end
	end
	return false
end

function Art.build(arena)
	local group=Instance.new("Folder")
	group.Name="TERMINAL ZÉRO / survival sectors"
	group.Parent=arena
	local built=0
	for _,a in ipairs(Plan.POCKETS) do
		if not Plan.clearPocket(a) or overlapsExisting(arena,a) then continue end
		local c=piece(group,"Pocket "..a.id,Vector3.new(a.w,a.h,a.d),Vector3.new(a.x,a.h/2,a.z),metal,STEEL,true)
		c:SetAttribute("MantleTarget",true)
		WorldPbr.apply(c,"warehouse_steel")
		for _,s in ipairs({-1,1}) do
			local z=a.z+s*(a.d/2+.045)
			piece(group,"Inset edge "..a.id,Vector3.new(a.w-.6,.19,.09),Vector3.new(a.x,a.h-.46,z),smooth,COLOR[a.tone],false)
			for i=-1,1 do
				piece(group,"Face panel "..a.id,Vector3.new(a.w/3-.16,a.h*.53,.13),
					Vector3.new(a.x+i*a.w/3,a.h*.47,z),metal,MID,false)
			end
		end
		built+=1
	end
	for _,a in ipairs(Plan.PLATES) do
		local zone=Plan.SECTORS[a.sector]
		local c=Color3.fromRGB(table.unpack(zone.rgb))
		local sign=piece(group,"Sector sign "..zone.code,Vector3.new(10.3,2.4,.28),
			Vector3.new(a.x,a.y,a.z),metal,STEEL,false)
		Plates.plate(sign,zone.code,zone.fr,zone.en,c)
		local y=a.y>12 and 13 or 0
		piece(group,"Slate sign support",Vector3.new(.23,math.max(.5,a.y-y),.23),
			Vector3.new(a.x,(a.y+y)/2,a.z),metal,STEEL,false)
	end
	-- Passive route strips do not hide the warning discs or add floor steps.
	for _,x in ipairs({-8.8,8.8}) do
		for i=0,5 do
			piece(group,"Muster guide",Vector3.new(.16,.025,4.0),Vector3.new(x,.027,122-i*5),smooth,GLOW,false)
		end
	end
	for _,x in ipairs({-13,13}) do
		for _,z in ipairs({14,22,30,38,46}) do
			piece(group,"Hall lane",Vector3.new(.15,.024,3.8),Vector3.new(x,.025,z),smooth,COLOR.AMBER,false)
		end
	end
	-- Open extraction plaza: outboard pylons mark the entrance, not the live circle.
	for _,x in ipairs({-12,12}) do
		piece(group,"Extraction plaza pylon",Vector3.new(1.3,4.6,1.3),Vector3.new(x,2.3,149),metal,STEEL,false)
		piece(group,"Extraction plaza lens",Vector3.new(.94,.24,1.35),Vector3.new(x,4.30,149),smooth,GLOW,false)
	end
	group:SetAttribute("TZCoverPockets",built)
	group:SetAttribute("TZMapSectors",#Plan.SECTORS)
end
return Art
