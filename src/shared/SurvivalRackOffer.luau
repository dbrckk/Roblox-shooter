local Plan=if script then require(script.Parent:WaitForChild("SurvivalPlan")) else require("./SurvivalPlan")
local Station=if script then require(script.Parent:WaitForChild("SurvivalStationOffer")) else require("./SurvivalStationOffer")
local Rack={ATTRIBUTE="TZRackReceipt"}
local ROLES={
	Revolver={"Ronde","Tir précis","Precision sidearm"},
	VectorSMG={"Mistral","Tir rapide","Rapid fire"},
	Shotgun={"Onde","Courte portée","Close range"},
	Marksman={"Prisme","Tir posé","Deliberate fire"},
	Sniper={"Horizon","Longue portée","Long range"},
}
local TAGS={PAID=true,RETRY=true,CHANGED=true}

function Rack.name(id)
	local role=ROLES[id]
	return role and role[1]
end

function Rack.get(id,owned,points)
	local item=Plan.stock(id)
	if not item or not ROLES[id] then return nil end
	local balance=type(points)=="number" and points==points and math.abs(points)<1e11 and math.floor(math.max(points,0)) or 0
	local missing=math.max(item.price-balance,0)
	return {id=id,cost=item.price,missing=missing,gain=owned and 0 or 1,
		tag=owned and "FULL" or missing>0 and "LOW" or "READY"}
end

function Rack.caption(quote,fr)
	local role=ROLES[quote.id]
	if quote.tag=="FULL" then return role[1]..(fr and " · Déjà débloqué" or " · Already unlocked") end
	if quote.tag=="LOW" then
		return (fr and "%s · Manque %d pts" or "%s · Need %d pts"):format(role[1],quote.missing)
	end
	return role[1].." · "..role[fr and 2 or 3]
end

function Rack.encode(id,tag,at)
	if not Rack.name(id) or not TAGS[tag] then return nil end
	return ("%s:%s:%.3f"):format(id,tag,at)
end

function Rack.read(raw,now)
	if type(raw)~="string" or #raw>85 then return nil end
	local id,tag,at=raw:match("^(%a+):(%u+):(%d+%.%d+)$")
	at=tonumber(at)
	local item=id and Plan.stock(id)
	if not item or not Rack.name(id) or not TAGS[tag] or not at or now<at-.002 or now-at>=Station.NOTICE then return nil end
	return {id=id,tag=tag,cost=item.price,at=at}
end

function Rack.receipt(r,fr)
	if r.tag=="PAID" then
		return (fr and "%s débloqué · %d pts" or "%s unlocked · %d pts"):format(Rack.name(r.id),r.cost)
	end
	return Station.receipt(r,fr)
end

return Rack
