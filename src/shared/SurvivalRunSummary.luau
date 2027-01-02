-- Small, single-attribute result payload; never persisted or sent by clients.
local Summary = {}
Summary.ATTRIBUTE = "IYSurvivalRunSummary"
Summary.KEYS = {"kills","revives","relays","combos","frost","pulse","armor","defenses","beaconArmor"}
local LEGACY_FIELDS=8

local function safeCount(value)
	if type(value)~="number" or value~=value then return 0 end
	return math.clamp(math.floor(value),0,1000000)
end

function Summary.encode(tally,extracted)
	local fields = {extracted and "1" or "0"}
	for _, key in ipairs(Summary.KEYS) do table.insert(fields,tostring(safeCount(tally[key]))) end
	return table.concat(fields,",")
end

function Summary.decode(payload)
	if type(payload)~="string" or #payload>96 then return nil end
	local fields = string.split(payload,",")
	if (#fields~=LEGACY_FIELDS and #fields~=#Summary.KEYS+1) or (fields[1]~="0" and fields[1]~="1") then return nil end
	local values = {extracted=fields[1]=="1"}
	for i,key in ipairs(Summary.KEYS) do
		local field = fields[i+1]
		if i+1<=#fields and not string.match(field,"^%d+$") then return nil end
		values[key] = safeCount(tonumber(field))
	end
	return values
end

function Summary.feature(result)
	if result.combos>0 then return "combos",result.combos end
	if result.revives>0 then return "revives",result.revives end
	if result.relays>0 then return "relays",result.relays end
	if result.armor>0 then return "armor",result.armor end
	if result.pulse>0 then return "pulse",result.pulse end
	if result.frost>0 then return "frost",result.frost end
	return nil
end

function Summary.defenseLine(result,fr)
	if result.defenses<=0 then return nil end
	local text=(fr and "Défenses activées : %d" or "Defenses activated: %d"):format(result.defenses)
	if result.beaconArmor>0 then
		text..=(fr and " · +%d armure distribuée" or " · +%d armor shared"):format(result.beaconArmor)
	end
	return text
end

return Summary
