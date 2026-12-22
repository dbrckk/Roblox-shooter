"""Simulate delayed reload callbacks against the real server admission functions."""
from pathlib import Path
import tempfile, subprocess, sys
root=Path(__file__).resolve().parents[1]
src=(root/'src/server/WeaponService.luau').read_text()
def section(start,end):
    return src[src.index(start):src.index(end,src.index(start))]
program=r"""
local WeaponConfig=require("../src/shared/WeaponConfig")
local WeaponSpreadPolicy=require("../src/shared/WeaponSpreadPolicy")
local now=100
local os={clock=function() return now end}
local workspace={GetServerTimeNow=os.clock}
local Players={}
local p={Parent=Players,Character={}}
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
print("Seven firearms: reload delay, cancellation, global cadence, full magazine and shot accounting passed")
"""
with tempfile.TemporaryDirectory(dir=root) as tmp:
    path=Path(tmp)/'transactions.luau'
    path.write_text(program)
    subprocess.run([str(Path(sys.argv[1]).resolve()),str(path)],check=True)
