"""Simulate delayed reload callbacks against the real server admission functions."""
from pathlib import Path
import tempfile, subprocess, sys
root=Path(__file__).resolve().parents[1]
src=(root/'src/server/WeaponService.luau').read_text()
def section(start,end):
    return src[src.index(start):src.index(end,src.index(start))]
program=r"""
local WeaponConfig=require("../src/shared/WeaponConfig")
local SurvivalPlan=require("../src/shared/SurvivalPlan")
local WeaponSpreadPolicy=require("../src/shared/WeaponSpreadPolicy")
local now=100
local os={clock=function() return now end}
local mode="FFA"
local enemies={}
local workspace={GetServerTimeNow=os.clock,
    GetAttribute=function(_,name)
        if name=="IronYardMatchMode" then return mode end
        if name=="NeonMatchPhase" then return "LIVE" end
    end,
    FindFirstChild=function(_,name) if name=="IronYardSurvivalEnemies" then return enemies end end}
local Players={}
local unlocks={}
local p={Parent=Players,Character={GetAttribute=function() return false end},
    GetAttribute=function(_,name) return name=="IYSurvivalMember" or unlocks[name] end}
local state={equippedWeaponId="AssaultRifle",reloadUntil={},reloadTokens={},magazines={},
    lastFireAt={},lastSpreadAt={},spreadCount={}}
local function getState() return state end
local function getLiveCharacter() return p.Character,{} end
local function yes() return true end
local canUseWeapons=yes
local PracticeMode={matches=yes,active=function() return false end}
local RemoteGuard={allow=yes}
local PracticeRange={permitsWeapon=yes}
local shots=0
local Profile={add=function(_,key) assert(key=="Shots") shots+=1 end}
local remotes={}
local last
local function sendFeedback(_,msg) last=msg end
local callback
local task={delay=function(_,f) callback=f end}
"""
program+=section("local function survivalMode","local function damageHit")
program+=section("local function getLoaded","function WeaponService.refillPracticeMagazines")
program+=section("local function reloadWeapon","local function acceptedAimReady")
program+=section("local function acceptedRaycastSpread","local function randomSpread")
program+=section("local function onEquipWeapon","local function onSetAiming")
program+=r"""
for _,id in ipairs({"VectorSMG","Marksman","Revolver","AssaultRifle","Pistol","Shotgun","Sniper"}) do
    local config=WeaponConfig.get(id)
    local before=shots
    now+=4
    onEquipWeapon(p,id,0)
    assert(canFire(p,id,config))
    assert(not canFire(p,id,config))
    reloadWeapon(p,id,0)
    local obsolete=callback
    onEquipWeapon(p,"Knife",0)
    assert(not canFire(p,"Knife",WeaponConfig.get("Knife")))
    onEquipWeapon(p,id,0)
    now+=config.reloadSeconds+0.01
    obsolete()
    assert(state.magazines[id]==config.magazineSize-1)
    reloadWeapon(p,id,0)
    local finish=callback
    now+=config.reloadSeconds+0.01
    assert(not canFire(p,id,config),"shot admitted before delayed refill on "..id)
    assert(last.reloading and last.loaded==config.magazineSize-1)
    reloadWeapon(p,id,0)
    assert(callback==finish,"duplicate reload replaced pending refill")
    finish()
    assert(last.loaded==config.magazineSize and not last.reloading)
    for i=1,config.magazineSize do
        assert(canFire(p,id,config))
        local cone=acceptedRaycastSpread(p,id,config)
        if id=="VectorSMG" and i==1 then assert(cone==0.38) end
        now+=config.fireCooldown+0.001
    end
    assert(not canFire(p,id,config) and last.loaded==0)
    assert(shots-before==config.magazineSize+1)
end
for wave=1,200 do
    for crew=1,8 do
        local base=SurvivalPlan.forWave(wave,crew)
        assert(base.enemies<=42 and base.activeCap<=12)
        for i=1,base.enemies do
            local enemy=SurvivalPlan.enemyFor(wave,i,base)
            local phaser=enemy.kind=="PHASER"
            assert(enemy.health>0 and enemy.health<=(phaser and 440 or 380)
                and enemy.damage<=(phaser and 31 or 43) and enemy.speed<=21)
            if phaser then assert(wave%10==0) end
            if wave==1 then assert(enemy.kind=="WALKER") end
        end
    end
end
assert(SurvivalPlan.enemyFor(2,4,SurvivalPlan.forWave(2,1)).kind=="SPRINTER")
assert(SurvivalPlan.enemyFor(4,4,SurvivalPlan.forWave(4,1)).kind=="BRUISER")
assert(SurvivalPlan.isSurge(5) and SurvivalPlan.enemyFor(5,4,SurvivalPlan.forWave(5,1)).kind=="BRUISER")
assert(SurvivalPlan.reward("BRUISER")>SurvivalPlan.reward("SPRINTER"))
assert(SurvivalPlan.withinRescueWindow(10,11,8.5))
assert(not SurvivalPlan.withinRescueWindow(11,11,3))
assert(not SurvivalPlan.withinRescueWindow(10,11,8.501))
assert(not SurvivalPlan.withinRescueWindow(10,11,-1))
mode="SURVIVAL"
local before=shots
local zombie={Parent=enemies,GetAttribute=function(_,key) return key=="IronYardSurvivalEnemy" end}
assert(canDamage(p,nil,zombie))
p.Character.GetAttribute=function() return true end
assert(not canDamage(p,nil,zombie),"downed player must not deal damage")
p.Character.GetAttribute=function() return false end
assert(not canDamage(p,p,zombie),"friendly survival damage must be denied")
assert(not canDamage({GetAttribute=function() return false end},nil,zombie),"spectating player must not receive survival combat admission")
zombie.Parent={}
assert(not canDamage(p,nil,zombie),"only the active survival folder may receive damage")
now+=4
onEquipWeapon(p,"Knife",0)
assert(canFire(p,"Knife",WeaponConfig.get("Knife")))
assert(shots==before,"survival shots must not change competitive stats")
assert(SurvivalPlan.kitAvailable("AssaultRifle",nil) and not SurvivalPlan.kitAvailable("Shotgun",nil))
assert(SurvivalPlan.stock("Shotgun").price==460 and SurvivalPlan.kitAttribute("missing")==nil)
now+=4
onEquipWeapon(p,"Shotgun",0)
assert(state.equippedWeaponId=="Knife","locked survival equipment must not equip")
state.equippedWeaponId="Shotgun"
assert(not canFire(p,"Shotgun",WeaponConfig.get("Shotgun")),"a stale selected weapon cannot bypass ownership")
unlocks[SurvivalPlan.kitAttribute("Shotgun")]=true
state.magazines.Shotgun=nil -- fresh survival run after the prior PvP magazine check
onEquipWeapon(p,"Shotgun",0)
assert(state.equippedWeaponId=="Shotgun" and canFire(p,"Shotgun",WeaponConfig.get("Shotgun")))
assert(shots==before,"owned survival equipment must not change competitive stats")
unlocks[SurvivalPlan.kitAttribute("Shotgun")]=nil
now+=4
assert(not canFire(p,"Shotgun",WeaponConfig.get("Shotgun")),"new run must reject revoked equipment")
print("Seven firearms: reload delay, cancellation, global cadence, full magazine and shot accounting passed")
"""
with tempfile.TemporaryDirectory(dir=root) as tmp:
    path=Path(tmp)/'transactions.luau'
    path.write_text(program)
    subprocess.run([str(Path(sys.argv[1]).resolve()),str(path)],check=True)
