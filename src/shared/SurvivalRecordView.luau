-- Per-round recognition. The last confirmed database values are tracked separately.
local View={ATTRIBUTE="TZRoundRecord"}
local KINDS={WAVE=true,EXTRACTION=true}
local STATUSES={SAVED=true,LOCAL=true,PENDING=true,SAVING=true,OFFLINE=true,LOADING=true}

function View.pick(run,base,best,saved,storage,loaded)
	if not run then return nil end
	for _,key in ipairs({"extracted","cleared"}) do
		local value=run[key]
		if value>0 and value>base[key] and value==best[key] then
			local status=storage
			if status~="LOCAL" and saved[key]>=value then status="SAVED" end
			return {kind=key=="extracted" and "EXTRACTION" or "WAVE",value=value,status=status,
				known=loaded or status=="LOCAL"}
		end
	end
	return nil
end

function View.encode(record)
	if not record then return nil end
	return ("%s,%d,%s,%d"):format(record.kind,record.value,record.status,record.known and 1 or 0)
end

function View.decode(raw)
	if type(raw)~="string" or #raw>42 then return nil end
	local kind,n,status,known=raw:match("^(%u+),(%d+),(%u+),([01])$")
	n=tonumber(n)
	if not KINDS[kind] or not STATUSES[status] or not n or n<1 or n>10000 then return nil end
	return {kind=kind,value=n,status=status,known=known=="1"}
end

function View.caption(record,fr)
	local extraction=record.kind=="EXTRACTION"
	local name=extraction and "Extraction" or (fr and "Vague" or "Wave")
	local text
	if record.status=="SAVED" then
		text=record.known and (fr and "Record sauvegardé" or "Best saved") or (fr and "Sauvegarde confirmée" or "Save confirmed")
	elseif record.status=="LOCAL" then text=fr and "Record de session" or "Session best"
	elseif record.status=="OFFLINE" then text=fr and "Non sauvegardé" or "Not saved"
	elseif record.status=="LOADING" then text=fr and "Record en lecture" or "Checking best"
	elseif record.status=="SAVING" then text=fr and "Sauvegarde en cours" or "Saving"
	else text=fr and "Sauvegarde en attente" or "Save pending" end
	return ("%s %d · %s"):format(name,record.value,text)
end
return View
