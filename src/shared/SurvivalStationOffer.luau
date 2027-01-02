-- Shared preview arithmetic. Only the server can settle an offer.
local Plan=if script then require(script.Parent:WaitForChild("SurvivalPlan")) else require("./SurvivalPlan")
local Offer={}
Offer.ATTRIBUTE="TZStationReceipt"
Offer.NOTICE=3.1
Offer.HOLD=.65
Offer.SLACK=.16
Offer.TTL=1.85
Offer.MAX_RELEASE=.20
local KINDS={AID=true,ARMOR=true}
local TAGS={PAID=true,FULL=true,LOW=true,CHANGED=true,RETRY=true}

local function finite(value)
	return type(value)=="number" and value==value and math.abs(value)<1e11
end

function Offer.get(kind,mask,health,maxHealth,armor,points)
	if not KINDS[kind] or not finite(health) or health<=0 or not finite(maxHealth) or maxHealth<=0 then return nil end
	local cost=Plan.supplyPrice(kind,mask)
	local gain=kind=="AID" and math.min(Plan.AID_HEAL,math.max(0,maxHealth-health))
		or math.max(0,Plan.ARMOR_CAPACITY-(finite(armor) and math.max(0,armor) or 0))
	local balance=finite(points) and math.max(0,math.floor(points)) or 0
	local missing=math.max(0,cost-balance)
	return {kind=kind,cost=cost,gain=gain,missing=missing,
		tag=gain<.005 and "FULL" or missing>0 and "LOW" or "READY"}
end

function Offer.verify(held,current,identity,now)
	if not current then return "RETRY" end
	if current.tag~="READY" then return current.tag end
	if not held or held.identity~=identity or not finite(held.at) or not finite(now)
		or now-held.at<Offer.HOLD-Offer.SLACK or now-held.at>Offer.TTL
		or (held.release and (held.release-held.at<Offer.HOLD-Offer.SLACK or now-held.release>Offer.MAX_RELEASE)) then return "RETRY" end
	if held.tag~="READY" or current.cost>held.cost or current.gain+.005<held.gain then return "CHANGED" end
	return "PAID"
end

function Offer.encode(kind,tag,cost,gain,balance,time)
	if not KINDS[kind] or not TAGS[tag] then return nil end
	return ("%s:%s:%d:%.2f:%d:%.3f"):format(kind,tag,cost,gain,balance,time)
end

function Offer.read(raw,now)
	if type(raw)~="string" or #raw>85 then return nil end
	local kind,tag,cost,gain,balance,at=raw:match("^(%u+):(%u+):(%d+):(%d+%.%d+):(%d+):(%d+%.%d+)$")
	cost,gain,balance,at=tonumber(cost),tonumber(gain),tonumber(balance),tonumber(at)
	if not KINDS[kind] or not TAGS[tag] or not at or now<at-.002 or now-at>=Offer.NOTICE
		or not cost or cost>350 or not gain or gain>60 or not finite(balance)
		or (tag=="PAID" and (gain<.005 or cost<=0)) then return nil end
	return {kind=kind,tag=tag,cost=cost,gain=gain,balance=balance,at=at}
end

function Offer.amount(value,fr)
	local text=("%.2f"):format(value):gsub("0+$",""):gsub("%.$","")
	return fr and text:gsub("%.",",") or text
end

function Offer.caption(quote,fr)
	local name=quote.kind=="AID" and (fr and "Soins" or "Aid") or (fr and "Armure" or "Armor")
	local unit=quote.kind=="AID" and (fr and "PV" or "HP") or (fr and "armure" or "armor")
	if quote.tag=="FULL" then return name..(fr and " · Déjà au maximum" or " · Already full") end
	if quote.tag=="LOW" then
		return (fr and "+%s %s · Manque %d pts" or "+%s %s · Need %d pts")
			:format(Offer.amount(quote.gain,fr),unit,quote.missing)
	end
	return ("+%s %s"):format(Offer.amount(quote.gain,fr),unit)
end

function Offer.receipt(receipt,fr)
	if receipt.tag=="PAID" then
		local unit=receipt.kind=="AID" and (fr and "PV" or "HP") or (fr and "armure" or "armor")
		return (fr and "+%s %s · %d pts payés" or "+%s %s · %d pts paid")
			:format(Offer.amount(receipt.gain,fr),unit,receipt.cost)
	elseif receipt.tag=="CHANGED" then return fr and "Offre modifiée · Aucun point dépensé" or "Offer changed · No points spent"
	elseif receipt.tag=="RETRY" then return fr and "Maintien à refaire · Aucun débit" or "Hold again · No charge"
	end
	return nil
end
return Offer
