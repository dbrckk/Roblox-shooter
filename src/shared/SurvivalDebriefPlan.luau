-- Authoritative team facts, separate from personal tallies and career saves.
local Plan={}
Plan.ATTRIBUTE="TZSurvivalDebrief"
local OUTCOMES={EXTRACTED=true,TIMEOUT=true,TEAM_DOWN=true}
local BOSSES={NONE=true,BREAKER=true,PHASER=true}
local EVAC={NONE=true,STAY=true,UNARMED=true,SPLIT=true,HOLD=true,NO_CREW=true}

local function number(n,max)
	return type(n)=="number" and n==n and math.clamp(math.floor(n),0,max) or 0
end

function Plan.encode(outcome,wave,left,mask,boss,evac,evacWave,crew,downs,revives,kills,cleared,breakers,phasers,evacPresent,evacTotal)
	if not OUTCOMES[outcome] then return nil end
	local total=evac=="SPLIT" and number(evacTotal,8) or 0
	local present=number(evacPresent,total)
	if present==total then present,total=0,0 end
	return table.concat({"3",outcome,number(wave,9999),number(left,42),number(mask,3),
		BOSSES[boss] and boss or "NONE",EVAC[evac] and evac or "NONE",
		number(evacWave,9999),number(crew,8),number(downs,9999),number(revives,9999),
		number(kills,999999),number(cleared,9999),number(breakers,9999),number(phasers,9999),present,total},",")
end

function Plan.decode(raw)
	if type(raw)~="string" or #raw>115 then return nil end
	local f=string.split(raw,",")
	local detailed=f[1]=="3" and #f==17
	local modern=detailed or (f[1]=="2" and #f==15)
	if not (modern or (f[1]=="1" and #f==11)) or not OUTCOMES[f[2]] or not BOSSES[f[6]] or not EVAC[f[7]] then return nil end
	local limits={[3]=9999,[4]=42,[5]=3,[8]=9999,[9]=8,[10]=9999,[11]=9999}
	if modern then limits[12],limits[13],limits[14],limits[15]=999999,9999,9999,9999 end
	if detailed then limits[16],limits[17]=8,8 end
	for i,limit in pairs(limits) do
		local value=tonumber(f[i])
		if not f[i]:match("^%d+$") or not value or value>limit then return nil end
		f[i]=value
	end
	if f[3]<1 or (f[2]=="EXTRACTED" and (f[4]~=0 or f[9]==0)) then return nil end
	if modern and (f[13]>f[3] or f[14]+f[15]>f[12]) then return nil end
	if detailed and ((f[17]==0 and f[16]~=0)
		or (f[17]>0 and (f[7]~="SPLIT" or f[16]>=f[17]))) then return nil end
	return {outcome=f[2],wave=f[3],left=f[4],mask=f[5],boss=f[6],evac=f[7],
		evacWave=f[8],crew=f[9],downs=f[10],revives=f[11],
		kills=f[12],cleared=f[13],breakers=f[14],phasers=f[15],evacPresent=f[16],evacTotal=f[17]}
end

local EVAC_TEXT={
	STAY={"Équipe restée par choix","Squad chose to stay"},
	UNARMED={"Balise non activée","Beacon not armed"},
	SPLIT={"Équipe non regroupée","Squad not together"},
	HOLD={"Maintien inachevé","Hold not completed"},
	NO_CREW={"Plus de survivant disponible","No survivor available"},
}
function Plan.lastWindow(report,fr)
	local label=EVAC_TEXT[report.evac]
	if report.outcome=="EXTRACTED" or not label or report.evacWave<1 or report.evacWave>report.wave then return nil end
	local text=label[fr and 1 or 2]
	if report.evac=="SPLIT" and report.evacTotal and report.evacTotal>0 then
		text=(fr and "%d/%d dans le cercle, dernier relevé" or "%d/%d in the ring at last check")
			:format(report.evacPresent,report.evacTotal)
	end
	return (fr and "Vague %d : %s" or "Wave %d: %s"):format(report.evacWave,text)
end

function Plan.teamLines(report,fr)
	if report.kills==nil then return "","" end
	local relays=report.mask==3 and 2 or report.mask~=0 and 1 or 0
	local team=(fr and "Équipe · %d vagues · %d élim. · %d/2 relais" or "Squad · %d waves · %d kills · %d/2 relays")
		:format(report.cleared,report.kills,relays)
	local extra=(fr and "%d secours réussis" or "%d revives"):format(report.revives)
	if report.breakers>0 then extra..=(fr and " · Brise-quai ×%d" or " · Dockbreaker ×%d"):format(report.breakers) end
	if report.phasers>0 then extra..=(fr and " · Déphaseur ×%d" or " · Phaser ×%d"):format(report.phasers) end
	return team,extra
end

function Plan.evacMiss(extracted,stayed,armed,present,total)
	if extracted then return "NONE" end
	if stayed then return "STAY" end
	if total<1 then return "NO_CREW" end
	if not armed then return "UNARMED" end
	return present<total and "SPLIT" or "HOLD"
end

function Plan.tip(report,personal)
	if report.outcome=="EXTRACTED" then return personal.extracted and "BUILD" or "REGROUP" end
	if report.boss~="NONE" then return report.boss end
	if report.outcome=="TIMEOUT" then return "CLOCK" end
	if report.evacWave>0 and report.wave-report.evacWave>=0 and report.wave-report.evacWave<=5 then
		if report.evac=="UNARMED" then return "ARM" end
		if report.evac=="SPLIT" or report.evac=="HOLD" then return "REGROUP" end
	end
	if report.crew>1 and report.downs>report.revives then return "RESCUE" end
	if report.mask<3 and report.wave>=2 then return "GRID" end
	return "SUPPLY"
end
return Plan
