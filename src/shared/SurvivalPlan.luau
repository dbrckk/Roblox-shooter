-- Pure difficulty rules shared by the survival director and offline checks.
local Plan = {}
Plan.TITLE = "TERMINAL ZÉRO"
Plan.ENABLED = true -- active only on the dedicated survival development branch
Plan.MAX_PLAYERS = 8
Plan.INTERMISSION = 9
Plan.DEPLOY_TIMEOUT = 20

-- A ready operator gets a full countdown even when character creation is slow.
function Plan.deploymentStep(ready, connected, now, deadline)
	if connected == 0 then return "EMPTY" end
	if ready > 0 then return "READY" end
	if now >= deadline then return "RETRY" end
	return "LOADING"
end
Plan.RESTART = 10
Plan.TIME_LIMIT = 180
Plan.WAVE_WARNING = 20

function Plan.waveFailure(alive, now, deadline)
	if alive < 1 then return "TEAM_DOWN" end
	if now >= deadline then return "TIMEOUT" end
	return nil
end

function Plan.waveClock(deadline, now)
	local seconds = math.max(0,math.ceil(deadline-now))
	return ("%d:%02d"):format(math.floor(seconds/60),seconds%60),
		seconds > 0 and seconds <= Plan.WAVE_WARNING
end


function Plan.forWave(wave, players)
	wave = math.clamp(math.floor(wave), 1, 200)
	players = math.clamp(math.floor(players), 1, Plan.MAX_PLAYERS)
	return {
		enemies = math.min(42, 4 + 2 * wave + 2 * (players - 1)),
		activeCap = math.min(12, 4 + players + math.floor(wave / 3)),
		health = math.min(240, 54 + 10 * wave),
		speed = math.min(16, 8 + .55 * wave),
		damage = math.min(35, 11 + 2 * wave),
		spawnDelay = math.max(.50, 1.30 - .04 * wave),
	}
end
function Plan.isSurge(wave)
	return wave > 0 and wave % 5 == 0
end

Plan.WAVE_PATTERNS = table.freeze({
	RUSH={fr="RUÉE",en="RUSH",hintFr="Sprinteurs par groupes",hintEn="Sprinters in bursts"},
	HEAVY={fr="COGNEURS",en="BRUISERS",hintFr="Renforts plus lourds",hintEn="Heavier reinforcements"},
	SPLIT={fr="ENCERCLEMENT",en="PINCER",hintFr="Deux fronts : surveillez les accès",hintEn="Two fronts: watch the approaches"},
})
function Plan.wavePattern(wave)
	if wave<3 then return "STANDARD" end
	local cycle=wave%5
	if cycle==0 then return "BOSS" end
	if cycle==3 then return "RUSH" end
	if cycle==4 then return "HEAVY" end
	if cycle==2 then return "SPLIT" end
	return "STANDARD"
end

function Plan.spawnCadence(pattern,ordinal,base)
	if pattern=="RUSH" then
		return ordinal%3==0 and base+.88 or math.max(.34,base*.46)
	end
	if pattern=="HEAVY" then return base+.17 end
	if pattern=="SPLIT" then
		return ordinal%2==0 and base+.42 or math.max(.40,base*.59)
	end
	return base
end

-- The penalty only ranks otherwise safe pads. It cannot admit a close or occupied pad.
function Plan.spawnDirectionPenalty(pattern,previous,sector)
	if pattern~="SPLIT" or not previous then return 0 end
	local angle=math.abs(sector-previous)
	angle=math.min(angle,8-angle)
	return (4-angle)*12
end

Plan.BOSS_HEALTH_ATTRIBUTE="TZSurvivalBossHealth"
local BOSS_NAMES={
	BREAKER={"BRISE-QUAI","DOCKBREAKER"},
	PHASER={"DÉPHASEUR","PHASER"},
}
function Plan.bossHealth(wave,kind,health,maxHealth)
	if not BOSS_NAMES[kind] or type(health)~="number" or type(maxHealth)~="number"
		or health<=0 or maxHealth<=0 then return nil end
	return ("%d,%s,%d"):format(wave,kind,math.clamp(math.ceil(100*health/maxHealth),1,100))
end
function Plan.bossHud(payload,wave,fr)
	if type(payload)~="string" or #payload>40 then return nil end
	local active,kind,hp=payload:match("^(%d+),([A-Z]+),(%d+)$")
	hp=tonumber(hp)
	if not wave or tonumber(active)~=wave or not BOSS_NAMES[kind] or not hp or hp<1 or hp>100 then return nil end
	return ("%s · %d%%"):format(BOSS_NAMES[kind][fr and 1 or 2],hp)
end

function Plan.enemyFor(wave, ordinal, base)
	local surge = Plan.isSurge(wave)
	if surge and ordinal==5 then
		if wave%10==0 then
			return {kind="PHASER",health=math.min(440,math.floor(base.health*2.15)),
				speed=base.speed*.82,damage=math.min(31,base.damage),
				attackDelay=1.48,windup=.64,scale=1.20,
				fracture=math.min(34,base.damage+3)}
		end
		return {kind="BREAKER",health=math.min(380,math.floor(base.health*2.35)),
			speed=base.speed*.69,damage=math.min(37,base.damage),
			attackDelay=1.6,windup=.70,scale=1.32,
			shockwave=math.min(42,base.damage+11)}
	end
	local pattern=Plan.wavePattern(wave)
	local bruiserEvery=(surge or pattern=="HEAVY") and 4 or 7
	if wave >= 4 and ordinal % bruiserEvery == 0 then
		return { kind = "BRUISER", health = math.min(380, math.floor(base.health * 1.65)),
			speed = base.speed * .72, damage = math.min(43, base.damage + 8),
			attackDelay = 1.55, windup = .65, scale = 1.18 }
	end
	local fast=ordinal%(surge and 3 or 4)==0
	if pattern=="RUSH" then fast=ordinal%3~=2 end
	if wave >= 2 and fast then
		return { kind = "SPRINTER", health = math.floor(base.health * .72),
			speed = math.min(21, base.speed + 4.5), damage = math.max(8, base.damage - 3),
			attackDelay = 1.0, windup = .35, scale = .94 }
	end
	return { kind = "WALKER", health = base.health, speed = base.speed, damage = base.damage,
		attackDelay = 1.2, windup = .45, scale = 1 }
end

Plan.SHOCK_RADIUS = 10
Plan.SHOCK_WINDUP = 1.35
Plan.SHOCK_RECOVERY = 4

function Plan.shockwaveWithin(dx,dy,dz)
	return math.abs(dy)<=5 and dx*dx+dz*dz<=Plan.SHOCK_RADIUS^2
end

Plan.FRACTURE_RADIUS = 6.5
Plan.FRACTURE_WINDUP = 1.95
Plan.FRACTURE_RECOVERY = 6
function Plan.fractureRange(distance)
	return distance >= 7 and distance <= 35
end
function Plan.fractureContains(dx,dy,dz)
	return math.abs(dy)<=4.5 and dx*dx+dz*dz<=Plan.FRACTURE_RADIUS^2
end
function Plan.fractureSeparated(dx,dz)
	return dx*dx+dz*dz >= (2*Plan.FRACTURE_RADIUS+3)^2
end

function Plan.reward(kind)
	if kind == "PHASER" then return 260 end
	if kind == "BREAKER" then return 240 end
	if kind == "BRUISER" then return 160 end
	if kind == "SPRINTER" then return 120 end
	return 100
end
Plan.BLEEDOUT = 18
Plan.RESCUE_REACH = 8.5
Plan.BOSS_DANGER_ATTRIBUTE="TZSurvivalBossDanger"
function Plan.encodeDanger(kind,deadline,first,second)
	local fields={kind,("%.5f"):format(deadline)}
	for _,point in ipairs({first,second}) do
		fields[#fields+1]=("%.5f,%.5f,%.5f"):format(point.X,point.Y,point.Z)
	end
	return table.concat(fields,",")
end
function Plan.localDanger(payload,now,x,y,z)
	if type(payload)~="string" or #payload>160 then return nil end
	local fields=string.split(payload,",")
	local kind,deadline=fields[1],tonumber(fields[2])
	if not deadline or deadline<=now or deadline-now>3 then return nil end
	if not ((kind=="B" and #fields==5) or (kind=="F" and (#fields==5 or #fields==8))) then return nil end
	local inside=kind=="B" and Plan.shockwaveWithin or Plan.fractureContains
	for i=3,#fields,3 do
		local px,py,pz=tonumber(fields[i]),tonumber(fields[i+1]),tonumber(fields[i+2])
		if px and py and pz and inside(x-px,y-py,z-pz) then return kind end
	end
	return nil
end

Plan.DEPLOY_SHIELD_SECONDS = 3
Plan.DEPLOY_SHIELD_PENDING = "TZDeploymentShieldPending"
Plan.DEPLOY_SHIELD_UNTIL = "TZDeploymentShieldUntil"
function Plan.armDeploymentShield(character,now)
	if not character or character:GetAttribute(Plan.DEPLOY_SHIELD_PENDING)~=true then return false end
	character:SetAttribute(Plan.DEPLOY_SHIELD_PENDING,nil)
	local expires=now+Plan.DEPLOY_SHIELD_SECONDS
	local existing=character:GetAttribute("NeonSpawnProtectedUntil")
	character:SetAttribute("NeonSpawnProtectedUntil",math.max(type(existing)=="number" and existing or 0,expires))
	character:SetAttribute(Plan.DEPLOY_SHIELD_UNTIL,expires)
	return true
end

Plan.RESCUE_HOLD = 1.2
Plan.RESCUE_AWARD = 75
Plan.RESCUE_NOTICE = 3
function Plan.withinRescueWindow(now, deadline, distance)
	return now < deadline and distance >= 0 and distance <= Plan.RESCUE_REACH
end
Plan.ARMOR_CAPACITY = 60
Plan.ARMOR_COST = 350
Plan.AID_COST = 200
Plan.AID_HEAL = 45

function Plan.splitDamage(damage, armor)
	damage = math.max(0, math.floor(damage))
	armor = math.clamp(math.floor(armor), 0, Plan.ARMOR_CAPACITY)
	local absorbed = math.min(armor, math.floor(damage / 2))
	return damage - absorbed, armor - absorbed
end

function Plan.clearBonus(wave)
	return math.min(150, 50 + 10 * math.max(1, math.floor(wave)))
end
Plan.EVACUATION_INTERVAL = 5
Plan.EVACUATION_WINDOW = 20
Plan.EVACUATION_HOLD = 2.5
Plan.EVACUATION_RADIUS = 9
Plan.EVACUATION_MAX_WINDOW = 40

function Plan.evacuationWindow(farthest)
	return math.clamp(math.ceil((farthest-Plan.EVACUATION_RADIUS)/10)+7,
		Plan.EVACUATION_WINDOW,Plan.EVACUATION_MAX_WINDOW)
end

function Plan.evacuationContains(x,y,z)
	return math.abs(y) <= 6 and x*x+z*z <= Plan.EVACUATION_RADIUS^2
end

function Plan.sameEvacuationTeam(team, previous, count)
	if #team ~= count then return false end
	for _, member in ipairs(team) do
		if previous[member.player] ~= member.character then return false end
	end
	return true
end


function Plan.isEvacuationWave(wave)
	return wave > 0 and wave % Plan.EVACUATION_INTERVAL == 0
end

function Plan.evacuationStep(armed, inside, alive, now, since, deadline)
	if not armed or alive < 1 or inside ~= alive or now >= deadline then return nil,false end
	since = since or now
	return since, now - since >= Plan.EVACUATION_HOLD
end

function Plan.spawnScore(nearest)
	if nearest < 24 then return nil end
	return math.abs(nearest - 56)
end
function Plan.attackStep(now, inReach, windupUntil, readyAt, windup, cooldown)
	if windupUntil then
		if now < windupUntil then return windupUntil,readyAt,"WAIT" end
		return nil,now+cooldown,inReach and "STRIKE" or "MISS"
	end
	if inReach and now >= readyAt then return now+windup,readyAt,"TELEGRAPH" end
	return nil,readyAt,"CHASE"
end
function Plan.relayCount(mask)
	return mask == 3 and 2 or (mask == 1 or mask == 2) and 1 or 0
end

function Plan.activateRelay(mask, index)
	if index ~= 1 and index ~= 2 then return mask end
	if mask == 3 or mask == index then return mask end
	return mask == 0 and index or 3
end

function Plan.supplyPrice(kind, mask)
	local powered = mask == 3
	if kind == "AID" then return powered and 150 or Plan.AID_COST end
	if kind == "ARMOR" then return powered and 250 or Plan.ARMOR_COST end
	return nil
end
Plan.KIT_ORDER = table.freeze({"AssaultRifle","Pistol","Knife","VectorSMG","Shotgun","Marksman","Sniper","Revolver"})
local STOCK = table.freeze({
	VectorSMG = table.freeze({price=360, name="VECTOR SMG"}),
	Shotgun = table.freeze({price=460, name="POMPE / SHOTGUN"}),
	Marksman = table.freeze({price=620, name="CARABINE / MARKSMAN"}),
	Sniper = table.freeze({price=780, name="PRÉCISION / SNIPER"}),
	Revolver = table.freeze({price=320, name="REVOLVER"}),
})
function Plan.stock(weaponId)
	return STOCK[weaponId]
end
function Plan.kitAttribute(weaponId)
	return STOCK[weaponId] and ("IYSurvivalKit_" .. weaponId) or nil
end
function Plan.kitAvailable(weaponId, unlocked)
	return weaponId=="AssaultRifle" or weaponId=="Pistol" or weaponId=="Knife"
		or (STOCK[weaponId] ~= nil and unlocked == true)
end
function Plan.routeGoal(stage, rescue, relay, aid, armor, fieldAid, fieldArmor)
	if stage == "EXTRACT" then return "EXTRACT" end
	if stage ~= "PREPARE" and stage ~= "WAVE" then return nil end
	if stage == "WAVE" and rescue then return "RESCUE" end
	if fieldAid then return "FIELD_AID" end
	if aid then return "AID" end
	if fieldArmor then return "FIELD_ARMOR" end
	if relay then return "RELAY" end
	if armor then return "ARMOR" end
	return nil
end

-- Heuristic hint, not a path: allow time for moving and holding the prompt.
function Plan.rescueGuideScore(distance,remaining,walkSpeed,blocked)
	local travel=math.max(0,distance-Plan.RESCUE_REACH)/math.max(4,walkSpeed)
	local setup=Plan.RESCUE_HOLD+.28+(blocked and 1 or 0)
	if remaining<=travel+setup then return nil end
	-- Give urgent but reachable allies a small priority over a much less urgent one.
	return travel+(blocked and 1 or 0)+math.min(remaining,12)*.15
end

function Plan.routeSector(right, forward)
	local angle = math.atan2(right, forward)
	local index = math.floor((angle+math.pi/8)/(math.pi/4)) % 8 + 1
	return index, math.deg(angle)
end

function Plan.relayActive(mask, index)
	return mask == 3 or mask == index
end
Plan.NAV_REROUTE_AFTER = 8
Plan.NAV_RECOVER_AFTER = 17
Plan.NAV_VISIBLE_LIMIT = 90

function Plan.navRecovery(now,lastProgress,retried,lastHit)
	local age = now-lastProgress
	if age >= Plan.NAV_RECOVER_AFTER and now-lastHit >= 3 then return "RECOVER" end
	if age >= Plan.NAV_REROUTE_AFTER and not retried then return "REROUTE" end
	return nil
end

function Plan.safeReentry(distance, occluded)
	return distance >= 30 and (occluded or distance >= Plan.NAV_VISIBLE_LIMIT)
end
local function recordWave(value)
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then return 0 end
	return math.min(10000,math.floor(value))
end

function Plan.mergeRecord(a,b)
	a = type(a) == "table" and a or {}
	b = type(b) == "table" and b or {}
	local extracted = math.max(recordWave(a.extracted),recordWave(b.extracted))
	return {cleared=math.max(recordWave(a.cleared),recordWave(b.cleared),extracted),extracted=extracted}
end

function Plan.recordDirty(current,saved)
	return current.cleared > saved.cleared or current.extracted > saved.extracted
end
function Plan.lightMood(stage, power, surge, reduced)
	if not reduced and stage == "EXTRACT" then return "EVAC" end
	if not reduced and stage == "WAVE" and surge then return "ALERT" end
	if power >= 2 then return "RESTORED" end
	return "EMERGENCY"
end
return Plan
