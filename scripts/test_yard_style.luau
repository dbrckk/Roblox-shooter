local Style=require("../src/shared/YardStyle")
local E=require("../src/shared/EnvironmentProfile")
local Shell=require("../src/shared/CartridgeEjectionPolicy")
local Vfx=require("../src/shared/CombatVfxProfile")
local Audio=require("../src/shared/WeaponAudioPolicy")
local Role=require("../src/shared/WeaponPartMotionRole")
local seen={}
for _,id in ipairs({"YARD","SKY","DOCK","SORTING","FOUNDRY"}) do
    local p=Style.palette(id)
    assert(not seen[p] and p.metal<0.6)
    seen[p]=true
    for _,color in ipairs({p.grade,p.sky,p.sun}) do
        assert(#color==3)
        for _,v in ipairs(color) do assert(v>=0 and v<=255) end
    end
    assert(not E.fixtureStyle(id,"ECO",true))
    if id~="YARD" and id~="SORTING" then assert(E.fixtureStyle(id,"BALANCED",true).range>33) end
end
assert(Style.palette("")==Style.palette("YARD"))
local reverbs={}
for _,id in ipairs({"YARD","SKY","DOCK","SORTING","FOUNDRY"}) do
    local name=Style.reverb(id)
    assert(type(name)=="string" and #name>0 and not reverbs[name], "reverb "..id)
    reverbs[name]=true
end
assert(Style.reverb("")==Style.reverb("YARD"))
for _,n in ipairs({25,100,250,500}) do
    local before,nextTier=Style.finish(n-1)
    local after,goal=Style.finish(n)
    assert(nextTier==n and after~=before and after[1]==n)
    assert(goal and goal>n or n==500)
end
assert(not Style.finish(0) and Style.inspect(0)==0 and Style.inspect(1.8)==0)
assert(Style.inspect(0.7)==1)
for i=0,200 do
    local x=Style.inspect(i/100)
    assert(x>=0 and x<=1)
end
for _,id in ipairs({"Marksman","VectorSMG","AssaultRifle"}) do
    assert(Role.classify(id,"BoltInset")==Role.RIFLE_CHARGING_HANDLE)
    assert(Shell.plan(id,"BALANCED",false,2).anchor=="EjectionPort")
    assert(not Shell.plan(id,"ECO",false,2))
end
assert(not Shell.plan("VectorSMG","BALANCED",true,1))
assert(not Shell.plan("Revolver","QUALITY",false,1))
local signatures={}
for _,id in ipairs({"Marksman","VectorSMG","Revolver","AssaultRifle"}) do
    local s=Vfx.muzzleSignature(id)
    assert(not signatures[s] and s.duration<0.1)
    signatures[s]=true
end
assert(Audio.select("ECO",true,0,true,0,"VectorSMG",true).volume<1)
print("Yard style: five palettes, inspect, mastery, mechanisms, FX and audio passed")
