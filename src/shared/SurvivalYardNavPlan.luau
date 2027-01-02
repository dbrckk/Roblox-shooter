local Passages=if script then require(script.Parent:WaitForChild("SurvivalYardPassages")) else require("./SurvivalYardPassages")
local Plan={TTL=7.5,RETRY=.85}
local function length(x,z) return math.sqrt(x*x+z*z) end

function Plan.near(spot,a,b)
	return math.abs(a.y-b.y)<3 and a.y>=0 and a.y<=6 and b.y>=0 and b.y<=6
		and math.abs(a.x-spot.x)<=26 and math.abs(a.z-spot.z)<=29
		and math.abs(b.x-spot.x)<=26 and math.abs(b.z-spot.z)<=29
end

function Plan.find(spot,a,b,radius,clear)
	if not Plan.near(spot,a,b) then return nil end
	local entry=Passages.DEPTH/2+radius+.9
	local outside=Passages.WIDTH/2+radius+.9
	local paths={}
	for _,x in ipairs({spot.x,spot.x-outside,spot.x+outside}) do
		for _,s in ipairs({-1,1}) do
			local p={x=x,z=spot.z+s*entry}
			local q={x=x,z=spot.z-s*entry}
			local cost=length(a.x-p.x,a.z-p.z)+2*entry+length(q.x-b.x,q.z-b.z)
			table.insert(paths,{p=p,q=q,cost=cost})
		end
	end
	table.sort(paths,function(l,r)
		if l.cost==r.cost then return l.p.x<r.p.x or (l.p.x==r.p.x and l.p.z<r.p.z) end
		return l.cost<r.cost
	end)
	-- The four shortest candidates are enough; use the standard navmesh for complex detours.
	for i=1,4 do
		local path=paths[i]
		if clear(a,path.p,radius) and clear(path.p,path.q,radius) and clear(path.q,b,radius) then
			return {path.p,path.q}
		end
	end
	return nil
end

function Plan.arrived(dx,dy,dz)
	return dx*dx+dz*dz<=1.9*1.9 and math.abs(dy)<=3.2
end

return Plan
