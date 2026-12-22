local Config=require("../src/shared/WeaponConfig")
local Spread=require("../src/shared/WeaponSpreadPolicy")
local Aim=require("../src/shared/AimStancePolicy")
local Pose=require("../src/shared/WeaponAimPose")
local Cadence=require("../src/shared/AutomaticFireCadence")
local Reticle=require("../src/shared/CrosshairFeedbackPolicy")
local smg=Config.get("VectorSMG")
local stamp,count,previous=nil,nil,0
for i=1,smg.magazineSize do
    local now=10+i*Cadence.waitSeconds(smg)
    local degrees,burst=Spread.next("VectorSMG",stamp,count,now,smg.spreadDegrees)
    assert(burst==math.min(i,Spread.MAX_BURST),"VX-9 burst missing")
    assert(degrees>=previous and degrees<=smg.spreadDegrees)
    if i==1 then assert(degrees==0.38) end
    if i>=6 then assert(degrees==smg.spreadDegrees) end
    assert(Aim.cone("VectorSMG",degrees,false)==degrees)
    assert(Aim.cone("VectorSMG",degrees,true)<degrees)
    stamp,count,previous=now,burst,degrees
end
local reset,n=Spread.next("VectorSMG",stamp,count,stamp+smg.reloadSeconds,smg.spreadDegrees)
assert(reset==0.38 and n==1)
assert(Reticle.kick("VectorSMG",9,false)<Reticle.kick("VectorSMG",0,true))
for _,id in ipairs({"VectorSMG","Marksman","Revolver"}) do
    local cfg=Config.get(id)
    assert(Cadence.isAutomatic(cfg)==(id=="VectorSMG"))
    local pose=Pose.get(id)
    assert(pose and pose.pitch==0 and pose.x==0)
    assert(math.abs(pose.z+0.09+pose.eyeRelief)<1e-6)
    -- Clear the front post (0.23 + half its height) and rear notch.
    assert(pose.y+0.30<0 and pose.y+0.30>=-0.02)
    assert(pose.y+0.305<0)
    assert(Aim.cone(id,cfg.spreadDegrees,true)<cfg.spreadDegrees)
    for _,range in ipairs({25,100,180}) do
        local hip=range*math.tan(math.rad(cfg.spreadDegrees))
        local aimed=range*math.tan(math.rad(Aim.cone(id,cfg.spreadDegrees,true)))
        assert(aimed>0 and aimed<hip)
    end
    if id~="VectorSMG" then
        local cone,burst=Spread.next(id,1,1,1.1,cfg.spreadDegrees)
        assert(burst==0 and cone==cfg.spreadDegrees)
    end
end
print("VX-9 full magazine, reload recovery, iron sights and ADS at 25/100/180 studs passed")
