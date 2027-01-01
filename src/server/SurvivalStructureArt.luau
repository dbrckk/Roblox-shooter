-- Cosmetics only. The native map owns all collision, queries and gate state.
local ServerStorage=game:GetService("ServerStorage")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Deck=require(Shared.CatwalkDeckPlan)
local Art={}

local function template(kind)
	local root=ServerStorage:FindFirstChild("TZ_VisualArt")
	local entry=root and root:FindFirstChild("HANGAR_"..kind)
	local item=entry and entry:FindFirstChild("MESH")
	if not entry or entry:GetAttribute("TZArtVersion")~=1 or not item or not item:IsA("MeshPart")
		or item.MeshId=="" or not item.Archivable then return nil end
	for _, child in ipairs(item:GetDescendants()) do
		if not child:IsA("SurfaceAppearance") then return nil end
	end
	return item
end

local function clone(kind,folder,anchor)
	local item=template(kind)
	if not item then return nil end
	local p=item:Clone()
	if not p then return nil end
	p.Name=kind
	p.CFrame=anchor*p.CFrame
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Transparency=0
	p.Parent=folder
	return p
end

function Art.gate(parent,ground)
	-- Install as a pair: losing the shutter art alone cannot imply an open route.
	if not (template("PORTAL") and template("SHUTTER")) then return nil end
	local folder=Instance.new("Folder")
	folder.Name="Terminal Zero portal skins"
	local portal=clone("PORTAL",folder,ground)
	local shutter=clone("SHUTTER",folder,ground)
	if not (portal and shutter) then folder:Destroy(); return nil end
	clone("TITLE",folder,ground*CFrame.new(0,17.45,-1.92))
	clone("DIRECTION",folder,ground*CFrame.new(13,8.5,-2.14))
	for _, x in ipairs({-18,-6,6,18}) do
		clone("ROOF_BAY",folder,ground*CFrame.new(x,18.55,0))
	end
	folder.Parent=parent
	return function(open)
		shutter.Transparency=open and 1 or 0
	end
end

local TRIM={DECK="DECK_TRIM",LANDING="LANDING_TRIM",RAMP="RAMP_TRIM",STEP="STEP_TRIM"}

function Art.rest(arena)
	local group=Instance.new("Folder")
	group.Name="Terminal Zero structure skins"
	local hits=0
	for _, part in ipairs(arena:GetChildren()) do
		if not part:IsA("BasePart") then continue end
		local size=part.Size
		local layout=Deck.forCollider(part.Name,size.X,size.Y,size.Z)
		if layout and clone(TRIM[layout.kind],group,part.CFrame*CFrame.new(0,size.Y/2,0)) then hits+=1 end
		if (part.Name=="WAREHOUSE / west wall" or part.Name=="WAREHOUSE / east wall")
			and size==Vector3.new(3,16,72) and part.Orientation==Vector3.zero and template("WALL_BAY") then
			local pending=Instance.new("Folder")
			pending.Name=part.Name.." skins"
			local count=0
			for i=1,6 do
				local ground=part.CFrame*CFrame.new(0,-8,(i-3.5)*12)*CFrame.Angles(0,math.pi/2,0)
				if clone("WALL_BAY",pending,ground) then count+=1 end
			end
			if count==6 then
				pending.Parent=group
				part.Transparency,part.CastShadow=1,false
				hits+=count
			else pending:Destroy() end
		end
	end
	group:SetAttribute("TZMountedPieces",hits)
	group:SetAttribute("TZVisualState",hits>0 and "MOUNTED" or "NATIVE_FALLBACK")
	group.Parent=arena
end

return Art
