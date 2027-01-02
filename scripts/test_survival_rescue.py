"""Exercise the actual co-op rescue controller with deterministic Roblox stand-ins."""
import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = (root / "src/server/SurvivalRescue.luau").read_text(encoding="utf-8")
body = src[src.index("local Rescue = {}"):]
stats_source = (root / "src/server/SurvivalRunStats.luau").read_text(encoding="utf-8")
stats_body = stats_source[stats_source.index("local Stats = {}"):]
program = r'''
local Plan = require("../src/shared/SurvivalPlan")

local Supply=require("../src/shared/SurvivalFieldSupply")
local HelpView=require("../src/shared/SurvivalCrewRescueView")
local Pose=require("../src/shared/SurvivalPosePlan")
do
    local W=math.pi/2
    local walk={Pose.pose("WALKER",W,8,10,nil,nil,nil,nil,nil,false)}
    local sprint={Pose.pose("SPRINTER",W,13,10,nil,nil,nil,nil,nil,false)}
    local bruiser={Pose.pose("BRUISER",W,6,10,nil,nil,nil,nil,nil,false)}
    assert(walk[7]=="MOVE" and sprint[5]>walk[5] and bruiser[5]<walk[5])
    assert(math.abs(walk[5]+walk[6])>.10 and math.abs(sprint[5]+sprint[6])<.0001)
    assert(bruiser[3]<-.15 and bruiser[4]>.15 and sprint[1]<walk[1])
    local pace=Pose.smoothPace(0,20,1/30)
    assert(pace>0 and pace<20 and Pose.smoothPace(pace,0,1/30)<pace)
    assert(Pose.smoothPace(pace,0,.1)==0 and Pose.smoothPace(0,100,.1)==24)
    for _,kind in ipairs({"WALKER","SPRINTER","BRUISER"}) do
        local first={Pose.gait(kind,0,8,false)}
        local looped={Pose.gait(kind,2*math.pi,8,false)}
        local quiet={Pose.gait(kind,1,8,true)}
        for i=1,6 do assert(math.abs(first[i]-looped[i])<.0001) end
        assert(quiet[1]==0 and quiet[2]==0 and quiet[5]==0 and quiet[6]==0)
        local before={Pose.pose(kind,0,0,10,nil,nil,nil,nil,nil,false)}
        local start={Pose.pose(kind,0,0,10,10.7,10,nil,nil,nil,false)}
        for i=1,6 do assert(math.abs(before[i]-start[i])<.0001) end
    end
    local still={Pose.pose("PHASER",W,12,10,nil,nil,nil,nil,nil,true)}
    assert(still[5]==0 and still[6]==0 and still[1]==0 and still[2]==0)
    local telegraph={Pose.pose("PHASER",0,0,10.99,11.95,10,nil,10,nil,false)}
    assert(telegraph[7]=="FRACTURE" and telegraph[1]~=telegraph[2])
    local ordinary={Pose.pose("PHASER",0,0,10.99,11.12,10.5,nil,10,nil,false)}
    assert(ordinary[7]=="WINDUP")
    local breaker={Pose.pose("BREAKER",0,0,11.01,11.35,10,nil,10,nil,false)}
    assert(breaker[7]=="SHOCK" and breaker[1]==breaker[2])
    local brace={Pose.pose("BREAKER",0,0,10.48,11.35,10,nil,10,nil,false)}
    local spread={Pose.pose("BREAKER",0,0,11.20,11.35,10,nil,10,nil,false)}
    local stillBreaker={Pose.pose("BREAKER",0,0,10.03,11.35,10,nil,10,nil,true)}
    assert(brace[3]>.23 and spread[3]<-.97 and spread[1]< -1.10)
    assert(stillBreaker[1]==spread[1] and stillBreaker[3]==spread[3])
    local strike={Pose.pose("BREAKER",0,0,11.35,nil,10,11.35,10,11.35,false)}
    assert(strike[7]=="RECOVERY" and math.abs(strike[1]-spread[1])<.0001)
    local follow={Pose.pose("BREAKER",0,0,11.47,nil,10,11.35,10,11.35,false)}
    assert(follow[1]>.6 and follow[1]==follow[2])
    assert(({Pose.pose("BREAKER",0,0,12.01,nil,10,11.35,10,11.35,false)})[7]=="IDLE")
    local hold={Pose.pose("PHASER",0,0,12.08,11.95,10,nil,10,nil,false)}
    assert(hold[7]=="FRACTURE")
    local recovery={Pose.pose("PHASER",0,0,12.08,nil,10,12.07,10,12.07,false)}
    assert(recovery[7]=="RECOVERY" and recovery[2]>recovery[1])
    local idle={Pose.pose("PHASER",0,0,15,nil,10,12.07,10,12.07,false)}
    assert(idle[7]=="IDLE")
    local reduced={Pose.pose("PHASER",0,0,10.1,11.95,10,nil,10,nil,true)}
    assert(reduced[7]=="FRACTURE" and reduced[2]==-1.31)
    assert(Pose.advance("PHASER",0,0,.1)==0 and Pose.advance("SPRINTER",0,18,.1)>Pose.advance("BRUISER",0,18,.1))
end
print("PASS: class-specific strides, asymmetric Phaser, bounded warning hold, recovery and reduced motion")
do
    local Coach=require("../src/shared/SurvivalFirstRunHints")
    local function context(opts)
        return setmetatable(opts,{__index={stage="PREPARE",wave=1,now=100,playing=true,
            best=0,records="SAVED",bonus=0}})
    end
    local guide=Coach.new()
    assert(Coach.step(guide,context({records="LOADING"}))==nil and not guide.eligible)
    assert(Coach.step(guide,context({playing=false}))==nil and not guide.eligible)
    assert(Coach.step(guide,context({}))=="MOVE")
    local wave=context({stage="WAVE",now=108})
    assert(Coach.step(guide,wave)=="FIRE")
    wave.loaded,wave.capacity=4,24
    assert(Coach.step(guide,wave)=="RELOAD")
    wave.hit=true
    wave.suppressed=true
    assert(Coach.step(guide,wave)==nil)
    wave.suppressed=false
    assert(Coach.step(guide,wave)=="RELOAD")
    wave.reloading=true
    assert(Coach.step(guide,wave)==nil)
    wave.now,wave.reloading,wave.loaded=112,false,2
    assert(Coach.step(guide,wave)==nil,"don't re-teach a confirmed reload")
    local nextWave=context({wave=2,now=122,cleared=1,best=1,bonus=60,freeModule=true})
    assert(Coach.step(guide,nextWave)=="CHOOSE_MODULE")
    nextWave.freeModule=false
    assert(Coach.step(guide,nextWave)=="FIRST_PAYOUT")
    nextWave.stage="WAVE"
    assert(Coach.step(guide,nextWave)==nil and guide.done)
    assert(Coach.step(guide,context({}))==nil,"never restart during a replay")
    local old=Coach.new()
    assert(Coach.step(old,context({best=8}))==nil and old.done)
    local preset=Coach.new()
    assert(Coach.step(preset,context({scenario=true}))==nil and preset.done)
    local first=Coach.new()
    local live=context({stage="WAVE",now=111})
    assert(Coach.step(first,live)=="FIRE")
    live.now=121
    assert(Coach.step(first,live)==nil,"don't nag indefinitely when the player is exploring")
    assert(Coach.input("Gamepad2",true)=="PAD" and Coach.input("Touch",false)=="TOUCH")
    assert(Coach.input("None",true)=="TOUCH" and Coach.input("MouseMovement",true)=="MOUSE")
    assert(Coach.text("RELOAD","TOUCH",true):find("RLD",1,true))
    assert(Coach.text("CHOOSE_MODULE","PAD",false,60):find("+60 PTS",1,true))
end
print("PASS: optional first-wave coaching, actual device labels and no repeat on replay")
local AudioPlan=require("../src/shared/SurvivalAudioPlan")
local stamp,played=AudioPlan.take(10,nil,10.2,true)
assert(stamp==10 and played)
assert(not select(2,AudioPlan.take(10,stamp,10.3,true)))
assert(not select(2,AudioPlan.take(11,stamp,12,true)))
stamp,played=AudioPlan.take(13,stamp,13.2,false)
assert(stamp==13 and not played)
assert(not select(2,AudioPlan.take(13,stamp,13.3,true)))
assert(not select(2,AudioPlan.take(100,stamp,13.3,true)))
assert(AudioPlan.cue("BREAKER",30) and not AudioPlan.cue("BREAKER",70))
assert(AudioPlan.cue("PHASER",25) and not AudioPlan.cue("PHASER",nil))
assert(AudioPlan.cue("AID") and AudioPlan.cue("ARMOR") and AudioPlan.cue("EXTRACT"))
print("PASS: audio cue freshness, mute and per-event deduplication")

assert(Supply.afterKill(1,6,"WALKER",0,0)==nil)
assert(Supply.afterKill(2,6,"WALKER",0,0)=="ARMOR")
assert(Supply.afterKill(2,14,"WALKER",0,0)=="AID")
assert(Supply.afterKill(2,7,"WALKER",0,0)==nil)
assert(Supply.afterKill(5,2,"BREAKER",3,1)=="AID")
assert(Supply.afterKill(10,9,"PHASER",1,3)=="ARMOR")
assert(Supply.gain("ARMOR",40,100,54,60)==6)
assert(Supply.gain("AID",90,100,35,60)==10)
assert(Supply.gain("AID",20,100,35,60)==24)
assert(Supply.gain("ARMOR",20,100,0,60)==18)
assert(Supply.gain("AID",0,100,0,60)==0 and Supply.gain("ARMOR",100,100,60,60)==0)
assert(Supply.activePhase("WAVE") and Supply.activePhase("PREPARE") and Supply.activePhase("EXTRACT"))
assert(not Supply.activePhase("DEFEAT") and not Supply.activePhase("EXTRACTED"))
print("PASS: supply thresholds, need-based boss reward and capped health or armor")
local Modules = require("../src/shared/SurvivalModules")
local Summary = require("../src/shared/SurvivalRunSummary")
local RunStats = (function()
''' + stats_body + r'''
end)()
local Players = {}
local now,blocked = 100,false
local workspace = {GetServerTimeNow=function() return now end, GetAttribute=function() return "LIVE" end,
    Raycast=function() return blocked and {} or nil end}
local function pos(n)
    return setmetatable({x=n,X=n,Y=0,Z=0,Magnitude=math.abs(n)},{__sub=function(a,b) return pos(a.x-b.x) end})
end
local RaycastParams = {new=function() return {} end}
local Enum = {RaycastFilterType={Exclude="exclude"}}
local Instance = {new=function()
    local prompt = {dead=false}
    function prompt:Destroy() self.dead=true end
    prompt.Triggered={Connect=function(_,callback) prompt.fire=callback end}
    prompt.PromptButtonHoldBegan={Connect=function(_,callback) prompt.hold=callback end}
    prompt.PromptButtonHoldEnded={Connect=function(_,callback) prompt.stop=callback end}
    return prompt
end}
local nextId=0
local function operator(x)
    nextId+=1
    local attrs={}
    local p={Parent=Players,DisplayName="Operator",UserId=nextId}
    function p:SetAttribute(k,v) attrs[k]=v end
    function p:GetAttribute(k) return attrs[k] end
    local h={Health=100,MaxHealth=100,AutoRotate=true,Parent=true}
    function h:TakeDamage(amount) self.Health=math.max(0,self.Health-amount) end
    local r={Anchored=false,Position=pos(x),Parent=true}
    local c={Parent=true}
    function c:FindFirstChildOfClass(k) if k=="Humanoid" then return h end end
    function c:FindFirstChild(k) if k=="HumanoidRootPart" then return r end end
    function c:SetAttribute(k,v) attrs[k]=v end
    function c:GetAttribute(k) return attrs[k] end
    p.Character=c
    return p,{player=p,character=c,root=r,humanoid=h}
end
''' + "local Rescue = (function()\n" + body + "\nend)()\n" + r'''
local stop,ready,phase=Plan.attackStep(10,true,nil,0,.45,1.2)
assert(stop==10.45 and phase=="TELEGRAPH")
local _,_,before=Plan.attackStep(10.44,true,stop,ready,.45,1.2)
local _,_,dodged=Plan.attackStep(10.45,false,stop,ready,.45,1.2)
local _,nextAt,hit=Plan.attackStep(10.45,true,stop,ready,.45,1.2)
assert(before=="WAIT" and dodged=="MISS" and hit=="STRIKE" and nextAt>11.6)
local _,_,cooldown=Plan.attackStep(11,true,nil,nextAt,.45,1.2)
assert(cooldown=="CHASE")
local stored=Plan.mergeRecord({cleared=12,extracted=5},{cleared=8,extracted=10})
assert(stored.cleared==12 and stored.extracted==10)
local stale=Plan.mergeRecord(stored,{cleared=1,extracted=0})
assert(not Plan.recordDirty(stale,stored))
assert(Plan.recordDirty(Plan.mergeRecord(stored,{cleared=18}),stored))
assert(Plan.mergeRecord(nil,{cleared=0/0,extracted=math.huge}).cleared==0)
assert(Plan.mergeRecord(nil,{cleared=1,extracted=5}).cleared==5)
assert(Plan.lightMood("WAVE",0,false,false)=="EMERGENCY")
assert(Plan.lightMood("PREPARE",2,false,false)=="RESTORED")
assert(Plan.lightMood("WAVE",2,true,false)=="ALERT")
assert(Plan.lightMood("EXTRACT",0,true,false)=="EVAC")
assert(Plan.lightMood("EXTRACT",0,true,true)=="EMERGENCY")
assert(Plan.lightMood("WAVE",2,true,true)=="RESTORED")
assert(Plan.clearBonus(1)==60 and Plan.clearBonus(50)==150)
assert(Plan.navRecovery(7.99,0,false,-100)==nil)
assert(Plan.navRecovery(8,0,false,-100)=="REROUTE")
assert(Plan.navRecovery(8,0,true,-100)==nil)
assert(Plan.navRecovery(17,0,true,16)==nil,"do not move a recently hit target")
assert(Plan.navRecovery(17,0,true,13)=="RECOVER")
assert(not Plan.safeReentry(29.9,true) and not Plan.safeReentry(89.9,false))
assert(Plan.safeReentry(30,true) and Plan.safeReentry(90,false))
assert(Plan.routeGoal("WAITING",true,true,true,true)==nil)
assert(Plan.routeGoal("EXTRACT",true,true,true,true)=="EXTRACT")
assert(Plan.routeGoal("WAVE",true,true,true,true)=="RESCUE")
assert(Plan.routeGoal("WAVE",false,true,true,true)=="AID")
assert(Plan.routeGoal("PREPARE",false,true,false,true)=="RELAY")
assert(Plan.routeGoal("PREPARE",false,false,false,true)=="ARMOR")
assert(Plan.routeGoal("EXTRACT",true,true,true,true,true,true)=="EXTRACT")
assert(Plan.routeGoal("WAVE",true,true,true,true,true,true)=="RESCUE")
assert(Plan.routeGoal("WAVE",false,true,true,true,true,true)=="FIELD_AID")
assert(Plan.routeGoal("WAVE",false,true,true,true,false,true)=="AID")
assert(Plan.routeGoal("WAVE",false,true,false,true,false,true)=="FIELD_ARMOR")
assert(Plan.rescueGuideScore(40,2,16,false)==nil)
assert(Plan.rescueGuideScore(8,2,16,false) and not Plan.rescueGuideScore(8,2,16,true))
assert(Plan.rescueGuideScore(15,4,16,false)<Plan.rescueGuideScore(15,10,16,false))
assert(Supply.guideCandidate("AID",20,0,110,100,16,40,100,0,60))
assert(not Supply.guideCandidate("AID",20,0,110,100,16,100,100,0,60))
assert(not Supply.guideCandidate("ARMOR",49,0,110,100,16,100,100,0,60))
assert(not Supply.guideCandidate("ARMOR",15,7,110,100,16,100,100,0,60))
assert(not Supply.guideCandidate("ARMOR",35,0,101,100,16,100,100,0,60))
assert(Supply.guideCandidate("ARMOR",15,0,110,100,16,100,100,10,60))
print("PASS: emergency guidance prioritizes reachable rescues and usable nearby supplies")
assert(Plan.routeSector(0,1)==1 and Plan.routeSector(1,1)==2)
assert(Plan.routeSector(1,0)==3 and Plan.routeSector(0,-1)==5 and Plan.routeSector(-1,0)==7)
assert(Plan.relayActive(1,1) and not Plan.relayActive(1,2) and Plan.relayActive(3,2))
assert(Plan.relayCount(0)==0 and Plan.relayCount(1)==1 and Plan.relayCount(2)==1 and Plan.relayCount(3)==2)
for first=1,2 do
    local mask=Plan.activateRelay(0,first)
    assert(mask==first and Plan.activateRelay(mask,first)==mask)
    assert(Plan.supplyPrice("AID",mask)==200 and Plan.supplyPrice("ARMOR",mask)==350)
    mask=Plan.activateRelay(mask,3-first)
    assert(mask==3 and Plan.activateRelay(mask,first)==3)
    assert(Plan.supplyPrice("AID",mask)==150 and Plan.supplyPrice("ARMOR",mask)==250)
end
assert(Plan.activateRelay(0,3)==0 and Plan.supplyPrice("UNKNOWN",3)==nil)
assert(not Plan.isEvacuationWave(0) and not Plan.isEvacuationWave(4))
assert(Plan.isEvacuationWave(5) and Plan.isEvacuationWave(10))
assert(Plan.spawnScore(23.9)==nil and Plan.spawnScore(50)<Plan.spawnScore(145))
local since,cleared=Plan.evacuationStep(false,2,2,10,nil,30)
assert(since==nil and not cleared,"no forced evacuation")
since,cleared=Plan.evacuationStep(true,2,2,10,nil,30)
assert(since==10 and not cleared)
since,cleared=Plan.evacuationStep(true,1,2,11,since,30)
assert(since==nil and not cleared,"leaving the zone resets the hold")
since,cleared=Plan.evacuationStep(true,2,2,12,nil,30)
local _, early=Plan.evacuationStep(true,2,2,14.49,since,30)
local _, ready=Plan.evacuationStep(true,2,2,14.5,since,30)
local _, timedOut=Plan.evacuationStep(true,2,2,30,since,30)
local _, none=Plan.evacuationStep(true,0,0,15,since,30)
assert(not early and ready and not timedOut and not none)
assert(Plan.evacuationWindow(0)==20 and Plan.evacuationWindow(220)==29 and Plan.evacuationWindow(900)==40)
assert(Plan.evacuationContains(9,6,0) and not Plan.evacuationContains(9,6.1,0))
assert(not Plan.evacuationContains(7,0,7))
local crew={ {player="A",character="a1"}, {player="B",character="b1"} }
local registered={A="a1",B="b1"}
assert(Plan.sameEvacuationTeam({crew[2],crew[1]},registered,2))
assert(not Plan.sameEvacuationTeam({crew[1]},registered,2))
assert(not Plan.sameEvacuationTeam({crew[1],{player="C",character="c1"}},registered,2))
assert(not Plan.sameEvacuationTeam({crew[1],{player="B",character="b2"}},registered,2))

for damage=1,60 do
    for armor=0,Plan.ARMOR_CAPACITY do
        local hp,left=Plan.splitDamage(damage,armor)
        assert(hp+armor-left==damage and hp>=math.ceil(damage/2) and left>=0 and left<=armor)
    end
end
assert(Plan.waveFailure(1,279.99,280)==nil)
assert(Plan.waveFailure(2,280,280)=="TIMEOUT")
assert(Plan.waveFailure(0,200,280)=="TEAM_DOWN")
assert(Plan.waveFailure(0,280,280)=="TEAM_DOWN")
local clock,warning=Plan.waveClock(280,100)
assert(clock=="3:00" and not warning)
clock,warning=Plan.waveClock(280,259.99)
assert(clock=="0:21" and not warning)
clock,warning=Plan.waveClock(280,260)
assert(clock=="0:20" and warning)
clock,warning=Plan.waveClock(280,281)
assert(clock=="0:00" and not warning)
assert(Plan.deploymentStep(0,1,100,120)=="LOADING")
assert(Plan.deploymentStep(0,1,119.99,120)=="LOADING")
assert(Plan.deploymentStep(0,1,120,120)=="RETRY")
assert(Plan.deploymentStep(1,2,119.99,120)=="READY")
assert(Plan.deploymentStep(1,1,120,120)=="READY")
assert(Plan.deploymentStep(0,0,108,120)=="EMPTY")
local a,t=operator(0)
local b,bState=operator(5)
local outsider=operator(2)
local allies={[a]=true,[b]=true}
local allow=true
local r=Rescue.new(function(player) return allies[player]==true end,function() return allow end)
a:SetAttribute("IYSurvivalArmor",60)
r:hit(t,40,now)
assert(t.humanoid.Health==80 and a:GetAttribute("IYSurvivalArmor")==40 and not r:isDown(a))
local originalFind = t.character.FindFirstChildOfClass
t.character.FindFirstChildOfClass=function(self,kind)
    if kind=="ForceField" then return {} end
    return originalFind(self,kind)
end
r:hit(t,40,now)
assert(t.humanoid.Health==80 and a:GetAttribute("IYSurvivalArmor")==40)
t.character.FindFirstChildOfClass=originalFind
a:SetAttribute("IYSurvivalArmor",0)
r:hit(t,100,now)
assert(r:isDown(a) and t.humanoid.Health==1 and t.root.Anchored and a:GetAttribute("IYSurvivalDownUntil")==118)
local prompt=r.pending[a].prompt
local function holdToComplete(p,who,releaseFirst)
    p.hold(who)
    now+=Plan.RESCUE_HOLD
    if releaseFirst then p.stop(who) end
    p.fire(who)
end
prompt.hold(a); prompt.hold(outsider); assert(r:isDown(a))
blocked=true;prompt.hold(b);assert(not r.pending[a].help);blocked=false
bState.root.Position=pos(9);prompt.hold(b);assert(not r.pending[a].help)
bState.root.Position=pos(8);holdToComplete(prompt,b,true)
assert(not r:isDown(a) and prompt.dead and t.humanoid.Health==45 and not t.root.Anchored)
assert(a:GetAttribute("NeonSpawnProtectedUntil")==now+3 and a:GetAttribute("IYSurvivalDownUntil")==nil)
assert(b:GetAttribute("IYSurvivalPoints")==75 and a:GetAttribute("IYSurvivalReviveNoticeUntil")==now+Plan.RESCUE_NOTICE)
prompt.stop(b);assert(t.humanoid.Health==45 and b:GetAttribute("IYSurvivalPoints")==75)
r:hit(t,100,now)
holdToComplete(r.pending[a].prompt,b,false)
assert(b:GetAttribute("IYSurvivalPoints")==75 and b:GetAttribute("IYSurvivalRescueAward")==0)
r:beginWave()
r:hit(t,100,now)
holdToComplete(r.pending[a].prompt,b,true)
assert(b:GetAttribute("IYSurvivalPoints")==150)
b:SetAttribute("IYSurvivalModule","MEDIC")
r:hit(t,100,now)
holdToComplete(r.pending[a].prompt,b,false)
assert(a:GetAttribute("NeonSpawnProtectedUntil")==now+5 and b:GetAttribute("IYSurvivalPoints")==150)

r:hit(t,100,now);now=r.pending[a].deadline;r:tick(now);assert(not r:isDown(a) and t.humanoid.Health==0 and not t.root.Anchored)
t.humanoid.Health=100;r:hit(t,100,now);r:finish(true);assert(t.humanoid.Health==45 and b:GetAttribute("IYSurvivalPoints")==150)
r:hit(t,100,now);r:finish(false);assert(t.humanoid.Health==0 and not r:isDown(a))
t.humanoid.Health=100;allow=false;r:hit(t,100,now);assert(t.humanoid.Health==0 and not r:isDown(a))
print("PASS: coop rescue enforces team, distance, line of sight, expiry, wave cleanup, and solo defeat")
do
    now=200
    local down,target=operator(0)
    local medic,helper=operator(5)
    local extra,other=operator(6)
    local spectator=operator(2)
    local team={[down]=true,[medic]=true,[extra]=true}
    local rescue=Rescue.new(function(player) return team[player]==true end,function() return true end)
    rescue:hit(target,100,now)
    local downPrompt=rescue.pending[down].prompt
    downPrompt.hold(spectator); downPrompt.hold(down)
    assert(not target.character:GetAttribute("TZRescueHelpUntil"))
    blocked=true
    downPrompt.hold(medic)
    assert(not target.character:GetAttribute("TZRescueHelpUntil"))
    blocked=false
    downPrompt.hold(medic)
    local deadline=target.character:GetAttribute("TZRescueHelpUntil")
    assert(target.character:GetAttribute("TZRescueHelper")==medic.UserId)
    assert(helper.character:GetAttribute("TZRescueWorkingUntil")==deadline)
    assert(HelpView.active(now,deadline) and HelpView.progress(now+.6,deadline,1.2)>.49)
    assert(HelpView.progress(deadline-.01,deadline,1.2)<1)
    assert(HelpView.hud(now+.72,218,deadline,1.2,true)=="ON TE RELÈVE · 60% · 18s")
    assert(HelpView.hud(now+.72,nil,deadline,1.2,false)=="REVIVE · KEEP HOLDING · 60%")
    assert(HelpView.hud(deadline-.01,nil,deadline,1.2,true)=="SECOURS · MAINTIENS · 90%")
    assert(not HelpView.hud(deadline,nil,deadline,1.2,true))
    assert(HelpView.hud(217,218,nil,1.2,true)=="À TERRE · FENÊTRE FERMÉE · 1s")
    assert(target.humanoid.Health==1 and not medic:GetAttribute("IYSurvivalPoints"))
    downPrompt.hold(extra); downPrompt.stop(extra)
    assert(target.character:GetAttribute("TZRescueHelper")==medic.UserId)
    downPrompt.stop(medic)
    assert(not target.character:GetAttribute("TZRescueHelpUntil") and not helper.character:GetAttribute("TZRescueWorkingUntil"))
    assert(not HelpView.hud(now,nil,helper.character:GetAttribute("TZRescueWorkingUntil"),1.2,true))
    assert(HelpView.hud(now,218,target.character:GetAttribute("TZRescueHelpUntil"),1.2,true)=="À TERRE · SECOURS 18s")
    downPrompt.hold(extra)
    other.root.Position=pos(12)
    now+=.2
    rescue:tick(now)
    assert(not target.character:GetAttribute("TZRescueHelpUntil") and not other.character:GetAttribute("TZRescueWorkingUntil"))
    downPrompt.hold(medic)
    rescue:hit(helper,100,now)
    assert(not target.character:GetAttribute("TZRescueHelpUntil") and not helper.character:GetAttribute("TZRescueWorkingUntil"))
    other.root.Position=pos(6)
    downPrompt.hold(extra)
    now+=1.46
    rescue:tick(now)
    assert(not target.character:GetAttribute("TZRescueHelpUntil") and target.humanoid.Health==1)
    downPrompt.hold(extra)
    now+=.44
    downPrompt.stop(extra)
    assert(rescue:isDown(down) and not other.character:GetAttribute("TZRescueWorkingUntil"))
    holdToComplete(downPrompt,extra,true)
    assert(not target.character:GetAttribute("TZRescueHelpUntil")
        and not other.character:GetAttribute("TZRescueWorkingUntil") and target.humanoid.Health==45)
    assert(extra:GetAttribute("IYSurvivalPoints")==75)
    assert(HelpView.pose(false,false,false)==nil)
    assert(HelpView.pose(true,true,false)<HelpView.pose(true,false,false))
    assert(not HelpView.active(now,nil) and not HelpView.active(now,now+20))
end
print("PASS: held rescue permits normal release ordering, cancels incomplete holds and clears both HUDs")
'''
drop_source=(root / "src/server/SurvivalFieldDrops.luau").read_text(encoding="utf-8")
drop_body=drop_source[drop_source.index("local Drops={}"):].removesuffix("return Drops\n")
program += r'''
do
    local function v(x,y,z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},{
            __add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
            __sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
        })
    end
    local Vector3={new=v}
    local CFrame={new=function() return setmetatable({},{__mul=function(a) return a end}) end,
        Angles=function() return {} end}
    local UDim2={fromOffset=function() return {} end,fromScale=function() return {} end}
    local Color3={fromRGB=function(...) return {...} end}
    local Enum={Material={SmoothPlastic=true},Font={GothamBold=true},RaycastFilterType={Include=true}}
    local wallX,floor,stage=nil,true,"WAVE"
    local arena={}
    local workspace={FindFirstChild=function() return arena end,
        GetServerTimeNow=function() return now end,GetAttribute=function() return stage end,
        Raycast=function(_,from,delta)
            if delta.Y==-10 then
                return floor and {Normal=v(0,1,0),Position=v(from.X,0,from.Z)} or nil
            end
            return from.X==wallX and {} or nil
        end}
    local RaycastParams={new=function() return {} end}
    local prompts,expiry={},{}
    local Instance={new=function(class)
        local e={Destroy=function(self) self.Parent=nil;self.destroyed=true end,
            SetAttribute=function(self,k,value) self[k]=value end}
        if class=="ProximityPrompt" then
            table.insert(prompts,e)
            e.Triggered={Connect=function(_,fn) e.click=fn end}
        end
        return e
    end}
    local task={delay=function(_,fn) table.insert(expiry,fn) end}
    local Stats={note=function() end}
''' + drop_body + r'''
    local a,ta=operator(1)
    local b,tb=operator(4)
    local c,tc=operator(17)
    local ghost=operator(0)
    ta.root.Position,tb.root.Position,tc.root.Position=v(1,3,0),v(4,3,0),v(17,3,0)
    local team=function() return {ta,tb,tc} end
    now=300
    assert(Drops.spawn(v(0,3,0),"AID",false,now,team))
    local first=prompts[1]
    first.click(a) -- all health full; the drop must remain
    assert(a:GetAttribute("TZSupplyUntil")==nil)
    ta.humanoid.Health,tb.humanoid.Health,tc.humanoid.Health=82,50,45
    first.click(ghost)
    assert(ta.humanoid.Health==82)
    wallX=1
    first.click(a) -- collector blocked
    assert(ta.humanoid.Health==82)
    wallX=4
    first.click(a) -- teammate behind cover or too far
    assert(ta.humanoid.Health==100 and tb.humanoid.Health==50 and tc.humanoid.Health==45)
    assert(a:GetAttribute("TZSupplyAmount")==18)
    ta.humanoid.Health=43
    first.click(a)
    assert(ta.humanoid.Health==43)
    wallX=nil
    assert(Drops.spawn(v(0,3,0),"ARMOR",false,now,team))
    assert(Drops.spawn(v(0,3,0),"AID",false,now,team))
    assert(not Drops.spawn(v(0,3,0),"AID",false,now,team))
    floor=false
    assert(not Drops.spawn(v(0,3,0),"ARMOR",true,now,team))
    floor=true
    assert(Drops.spawn(v(0,3,0),"ARMOR",true,now,team))
    a:SetAttribute("IYSurvivalArmor",48)
    b:SetAttribute("IYSurvivalArmor",20)
    prompts[2].click(a) -- old normal drop was replaced by the boss drop
    assert(a:GetAttribute("IYSurvivalArmor")==48)
    stage="EXTRACT"
    prompts[4].click(a)
    assert(a:GetAttribute("IYSurvivalArmor")==60 and b:GetAttribute("IYSurvivalArmor")==38)
    assert(a:GetAttribute("TZSupplyAmount")==12 and b:GetAttribute("TZSupplyAmount")==18)
    now=320
    prompts[3].click(a)
    assert(ta.humanoid.Health==43)
    for _,fn in ipairs(expiry) do fn() end
    Drops.clear()
end
print("PASS: supply runtime rejects blocked, expired and duplicate pickup, shares only in range, prioritizes boss drops")
'''
director = (root / "src/server/SurvivalService.luau").read_text(encoding="utf-8")
admission = director[director.index("local function registerJoin("):director.index("local function deployFirstWave(")]
program += r'''
do
    local WatchPlan=require("../src/shared/SurvivalWatchPlan")
    local members,loading,joined={}, {}, {}
    local joinSerial=0
    local Players={}
    local list,pending={},{}
    local touched,late={},{}
    local ModuleService={markLate=function(p) late[p]=true end}
    local attrs={IYSurvivalStage="PREPARE"}
    local workspace={SetAttribute=function(_,k,v) attrs[k]=v end,
        GetAttribute=function(_,k) return attrs[k] end,GetServerTimeNow=function() return 110 end}
    local task={spawn=function(fn) table.insert(pending,fn) end}
    local CrewArt={mount=function(char) touched[char]=true end}
    local function person(id)
        local p={UserId=id,Parent=Players,attrs={}}
        function p:GetAttribute(k) return self.attrs[k] end
        function p:SetAttribute(k,v) self.attrs[k]=v end
        function p:LoadCharacter() error("simulate failed spawn") end
        return p
    end
    function Players:GetPlayers() return table.clone(list) end
''' + admission + r'''
    local incumbents={}
    for i=1,7 do
        incumbents[i]=person(999+i)
        local p=incumbents[i]
        p.Character={FindFirstChildOfClass=function() return {Health=100} end}
        members[p]=true
        joined[p]=i
        table.insert(list,p)
    end
    joinSerial=7
    local first,second=person(800),person(400)
    table.insert(list,second); table.insert(list,first)
    registerJoin(first); registerJoin(second); registerJoin(first)
    assert(joined[first]<joined[second] and first:GetAttribute("IYSurvivalMember")==false)
    publishTeamSize()
    assert(first:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE)==1 and second:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE)==2)
    assert(not incumbents[1]:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE))
    assert(WatchPlan.status("WAVE",false,false,false,7,8,1)=="JOIN")
    assert(WatchPlan.status("WAVE",false,false,false,7,8,2)=="QUEUED")
    preparePlayers(false)
    assert(attrs.IYSurvivalTeamSize==8 and first:GetAttribute("IYSurvivalMember")==true)
    assert(not first:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE) and second:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE)==1)
    assert(WatchPlan.status("WAVE",false,false,false,8,8,1)=="FULL")
    publishTeamSize(incumbents[1])
    assert(attrs.IYSurvivalTeamSize==7 and second:GetAttribute(WatchPlan.QUEUE_ATTRIBUTE)==1)
    assert(not WatchPlan.visibleRank(0) and not WatchPlan.visibleRank(1.5))
    assert(WatchPlan.status("WAVE",false,true,false,8,8,1)=="RETURN")
    assert(first:GetAttribute("IYSurvivalDeploying")==true and not second:GetAttribute("IYSurvivalMember"))
    assert(late[first] and not late[second] and not late[incumbents[1]])
    assert(#pending==1 and touched[incumbents[1].Character])
    local function loadInto(p,onLoad)
        local char={SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k) return self[k] end,
            FindFirstChildOfClass=function() return {Health=100} end,
            Destroy=function(self) self.destroyed=true end}
        function p:LoadCharacter() self.Character=char; onLoad() end
        return char
    end
    local discarded=loadInto(first,function() attrs.IYSurvivalStage="WAVE" end)
    pending[1]()
    assert(discarded.destroyed and first.Character==nil and members[first])
    assert(first:GetAttribute(WatchPlan.DEFERRED_ATTRIBUTE)==true and not touched[discarded])
    assert(WatchPlan.status("WAVE",false,true,false,8,8,nil,true)=="DEFERRED")
    attrs.IYSurvivalStage="PREPARE"
    local arrive=loadInto(first,function() end)
    preparePlayers(false)
    assert(#pending==2)
    pending[2]()
    assert(first.Character==arrive and not arrive.destroyed and touched[arrive])
    assert(not first:GetAttribute(WatchPlan.DEFERRED_ATTRIBUTE) and not arrive.NeonSpawnProtectedUntil)
    assert(arrive:GetAttribute(Plan.DEPLOY_SHIELD_PENDING)==true)
    assert(Plan.armDeploymentShield(arrive,125))
    assert(arrive.NeonSpawnProtectedUntil==128 and arrive:GetAttribute(Plan.DEPLOY_SHIELD_UNTIL)==128)
    assert(not Plan.armDeploymentShield(arrive,132) and arrive.NeonSpawnProtectedUntil==128)
    local standing=loadInto(first,function() end)
    assert(not Plan.armDeploymentShield(standing,132) and not standing.NeonSpawnProtectedUntil)
    standing:SetAttribute(Plan.DEPLOY_SHIELD_PENDING,true)
    standing:SetAttribute("NeonSpawnProtectedUntil",140)
    assert(Plan.armDeploymentShield(standing,132) and standing.NeonSpawnProtectedUntil==140)
    assert(first:GetAttribute("IYSurvivalDeploying")==nil and loading[first]==nil)
    local candidates={{id=11},{id=9},{id=10}}
    assert(WatchPlan.choose(candidates,nil,false).id==9)
    assert(WatchPlan.choose(candidates,10,false).id==10)
    assert(WatchPlan.choose(candidates,10,true).id==11)
    assert(WatchPlan.choose(candidates,11,true).id==9)
    assert(WatchPlan.choose({{id=9},{id=11}},10,false).id==9)
    assert(WatchPlan.choose({},9,false)==nil)
    assert(WatchPlan.status("WAVE",false,false,false,8,8)=="FULL")
    assert(WatchPlan.status("PREPARE",false,true,true,8,8)=="LOADING")
    assert(WatchPlan.status("WAVE",false,false,false,6,8)=="JOIN")
    assert(WatchPlan.status("WAVE",false,true,false,8,8)=="RETURN")
    assert(WatchPlan.status("EXTRACT",false,false,false,6,8)=="EXTRACT")
    assert(WatchPlan.status("WAVE",true,true,false,8,8)==nil)
    assert(not WatchPlan.watching("DEFEAT",false) and not WatchPlan.watching("WAVE",true))
end
print("PASS: reserved survivors first, FIFO late joiners, bounded spectator selection and loading cleanup")
'''
deployment = director[director.index("local function deployFirstWave("):director.index("local spawnOverlap")]
program += r'''
do
    local readyAt, disconnectAt, expectedDeadline, calls, checks
    local task = {wait=function(dt) assert(dt==.25); now += dt end}
    local Players = {GetPlayers=function()
        return now < disconnectAt and {true} or {}
    end}
    local function living()
        checks += 1
        return now >= readyAt and {true} or {}
    end
    local function preparePlayers(reset)
        assert(reset and calls==1)
        calls += 1
    end
    local function status(phase,stage,wave,left,deadline)
        assert(phase=="WAITING" and stage=="DEPLOY" and wave==1 and left==0 and deadline==expectedDeadline)
        calls += 1
    end
''' + deployment + r'''
    local function scenario(ready, disconnect, expected, finished,minimum)
        now,readyAt,disconnectAt,expectedDeadline,calls,checks=100,ready,disconnect,120,0,0
        assert(deployFirstWave(minimum)==expected and now==finished)
        assert(calls==2 and checks<=81)
    end
    scenario(100,999,true,100)
    scenario(112,999,true,112)
    scenario(121,999,false,120)
    scenario(120,999,true,120)
    scenario(130,104,false,104)
    scenario(100,999,false,120,2)
end
print("PASS: live deployment code handles instant and slow loading, deadline, and disconnection")
'''
wave = director[director.index("local function runWave("):director.index("local function validInteraction")]
program += r'''
do
    local Drops={clear=function() end}
    local function createFieldDrop() end
    local enemies,waveReentries,nextReentryAt
    local team = {{}}
    local rescue = {tick=function() end,beginWave=function() end}
    local workspace = {GetServerTimeNow=function() return now end, SetAttribute=function() end}
    local function living() return team end
    local function status(phase,stage,wave,left,deadline)
        assert(phase=="LIVE" and stage=="WAVE" and wave==1 and left==6 and deadline==280)
        now=280
    end
''' + wave + r'''
    now,enemies=100,{}
    local ok,reason,left = runWave(1,{enemies=6})
    assert(not ok and reason=="TIMEOUT" and left==6)
    now,team=100,{}
    ok,reason,left = runWave(1,{enemies=6})
    assert(not ok and reason=="TEAM_DOWN" and left==6)
end
print("PASS: the wave director distinguishes deadline from team defeat")
'''
program += r'''
do
    assert(Plan.wavePattern(1)=="STANDARD" and Plan.wavePattern(2)=="STANDARD")
    assert(Plan.wavePattern(3)=="RUSH" and Plan.wavePattern(4)=="HEAVY")
    assert(Plan.wavePattern(5)=="BOSS" and Plan.wavePattern(7)=="SPLIT" and Plan.wavePattern(10)=="BOSS")
    local spec=Plan.forWave(3,1)
    local runners=0
    for i=1,spec.enemies do if Plan.enemyFor(3,i,spec).kind=="SPRINTER" then runners+=1 end end
    assert(runners==7 and spec.enemies==10)
    assert(Plan.enemyFor(4,4,Plan.forWave(4,1)).kind=="BRUISER")
    assert(Plan.spawnCadence("RUSH",2,1.1)<1.1 and Plan.spawnCadence("RUSH",3,1.1)>1.1)
    assert(Plan.spawnCadence("SPLIT",1,1.1)<Plan.spawnCadence("SPLIT",2,1.1))
    assert(Plan.spawnDirectionPenalty("SPLIT",8,8)==48)
    assert(Plan.spawnDirectionPenalty("SPLIT",8,4)==0)
    assert(Plan.spawnDirectionPenalty("STANDARD",8,8)==0)

    local Drops={clear=function() end}
    local function createFieldDrop() end
    local enemies,waveReentries,nextReentryAt={},0,0
    local team = {{}}
    local rescue = {tick=function() end,beginWave=function() end}
    local bossReadout,seenBoss,clearedBoss
    local workspace = {GetServerTimeNow=function() return now end, SetAttribute=function(_,key,value)
        if key==Plan.BOSS_HEALTH_ATTRIBUTE then
            if value then bossReadout=value; seenBoss=true elseif seenBoss then clearedBoss=true end
        end
    end,
        GetAttribute=function() return -1 end}
    local function living() return team end
    local function status() end
    local folder={}
    local RaycastParams = {new=function() return {} end}
    local Enum={RaycastFilterType={Exclude="Exclude"}}
    local function spawnPosition() return true end
    local serial,bossCount,byOrdinal=0,0,{}
    local Rig={create=function(_,_,spec)
        if spec.kind=="BREAKER" then bossCount+=1 end
        local model={Parent=folder,Destroy=function(self) self.Parent=nil end}
        return {model=model,humanoid={Health=100,MaxHealth=100},root={Position={Y=3}},spec=spec}
    end}
    local vanished=false
    local function updateEnemy(enemy)
        if not enemy.counted then
            enemy.counted=true
            byOrdinal[enemy.ordinal]=(byOrdinal[enemy.ordinal] or 0)+1
        end
        if enemy.spec.kind=="BREAKER" and not enemy.testWounded then
            enemy.testWounded=true
            enemy.humanoid.Health=34.2
        elseif serial>=5 and enemy.ordinal==2 and not vanished then
            vanished=true
            enemy.model.Parent=nil
        elseif enemy.ordinal~=2 or vanished then
            enemy.humanoid.Health=0
        end
    end
    local task={wait=function(dt) now+=dt; assert(now<180) end}
''' + wave + r'''
    now=0
    assert(runWave(5,Plan.forWave(5,1))==true)
    assert(vanished and bossCount==1 and serial==Plan.forWave(5,1).enemies+1)
    assert(byOrdinal[2]==2 and byOrdinal[5]==1)
    assert(seenBoss and clearedBoss and bossReadout=="5,BREAKER,35")
    assert(Plan.bossHud(bossReadout,5,true)=="BRISE-QUAI · 35%")
    assert(Plan.bossHud("10,PHASER,64",10,false)=="PHASER · 64%")
    assert(not Plan.bossHud(bossReadout,6,true) and not Plan.bossHud("5,WALKER,50",5,true))
    assert(not Plan.bossHud("5,BREAKER,0",5,true) and not Plan.bossHealth(5,"BREAKER",0,100))
end
print("PASS: structured wave variants, cadence and replacement preserve one boss even when a rig disappears")
'''
program += r'''
do
    local HordeFront=require("../src/shared/SurvivalHordeFront")
    local Drops={clear=function() end}
    local function createFieldDrop() end
    local enemies,waveReentries,nextReentryAt={},0,0
    local team={{root={Position={X=0,Z=0}}}}
    local rescue={tick=function() end,beginWave=function() end}
    local cues,spawnCount={},0
    local retrySpawn
    local workspace={GetServerTimeNow=function() return now end,GetAttribute=function() return -1 end,
        SetAttribute=function(_,key,value)
            if key==HordeFront.ATTRIBUTE and value then
                assert(spawnCount>0 and spawnCount~=retrySpawn)
                table.insert(cues,value)
            end
        end}
    local function living() return team end
    local function status() end
    local folder={}
    local RaycastParams={new=function() return {} end}
    local Enum={RaycastFilterType={Exclude="Exclude"}}
    local attempts,serial=0,0
    local function spawnPosition()
        attempts+=1
        if attempts==1 then return nil end
        return {X=attempts%3==0 and 144 or -144,Z=58}
    end
    local Rig={create=function(_,_,spec)
        spawnCount+=1
        local model={Parent=folder,Destroy=function(self) self.Parent=nil end}
        return {model=model,humanoid={Health=100},root={Position={Y=3}},spec=spec}
    end}
    local vanished=false
    local function updateEnemy(enemy)
        if not vanished and enemy.ordinal==1 then
            enemy.model.Parent=nil; vanished=true; retrySpawn=spawnCount+1
        else
            enemy.humanoid.Health=0
        end
    end
    local task={wait=function(dt) now+=dt; assert(now<180) end}
''' + wave + r'''
    now=20
    local spec=Plan.forWave(7,1)
    assert(runWave(7,spec))
    assert(vanished and spawnCount==spec.enemies+1 and #cues>=2 and #cues<math.ceil(spec.enemies/2)+1)
    local previous=0
    for _,cue in ipairs(cues) do
        local stamp=tonumber(cue:match("^7:(%d+%.%d+):"))
        assert(stamp and stamp-previous>=HordeFront.COOLDOWN-.001)
        assert(HordeFront.read(cue,7,stamp) and not HordeFront.read(cue,8,stamp))
        previous=stamp
    end
    assert(not HordeFront.record(nil,10,5,50,5,0,0))
    local one=HordeFront.record(nil,100,7,-111,149,0,0)
    assert(one.x==-120 and one.z==144)
    assert(not HordeFront.record(one,102,7,111,149,0,0))
    assert(not HordeFront.record(one,104,7,-111,149,0,0))
    assert(HordeFront.record(one,104,7,111,149,0,0))
    local encoded=HordeFront.encode(one)
    assert(HordeFront.read(encoded,7,101) and not HordeFront.read(encoded,7,103))
    assert(not HordeFront.read("7:100.000:0:999",7,101))
    assert(HordeFront.direction(48,0,1,0)==3)
    assert(HordeFront.direction(48,0,-1,0)==7)
    assert(HordeFront.direction(0,-48,1,0)==1)
    assert(HordeFront.direction(0,48,1,0)==5)
    assert(HordeFront.direction(2,2,1,0)==0 and not HordeFront.direction(350,0,1,0))
end
print("PASS: horde cues are based on real entries, never retries, bounded, and camera-relative")
'''
evacuation = director[director.index("local function offerEvacuation("):director.index("function Service.start()")]
program += r'''
do
    local attrs,holdEvents,markerStates,rosterEvents={},{},{},{}
    local EvacView=require("../src/shared/SurvivalEvacView")
    local Debrief=require("../src/shared/SurvivalDebriefPlan")
    local Mission=require("../src/shared/SurvivalMission")
    local relayMask,lastEvacOutcome,lastEvacWave,lastEvacPresent,lastEvacTotal=3,"NONE",0,0,0
    local noted,report={},nil
    local scenarioRun
    local Drops={clear=function() end}
    local Records={note=function(player,wave,extracted)
        assert(extracted==true and wave==5)
        noted[player]=true
    end,flushRound=function() end}
    local RunStats={finish=function(_,extracted) report=extracted end,rescues=function() return 1,1 end,
        teamProgress=function() return 18,5,1,0 end}
    local Replay={open=function() return 130 end,waitForNext=function() end}
    local workspace={GetServerTimeNow=function() return now end,SetAttribute=function(_,key,value)
        attrs[key]=value
        if key=="IYSurvivalEvacHoldUntil" and value then table.insert(holdEvents,value) end
        if key=="TZEvacRoster" and value then table.insert(rosterEvents,value) end
    end}
    local evacPad={Position=pos(0)}
    local evacPrompt={}
    local evacArmed,evacDeadline,staying,staySerial
    local StayVote=require("../src/shared/SurvivalStayVote")
    local function closeStayVote()
        staying=nil
        workspace:SetAttribute("TZStayToken",nil)
    end
    local function updateStayVote(team,at)
        local _,_,advance=StayVote.evaluate(staying,team,at,evacArmed)
        return advance
    end
    local function showEvacMarkers(state) table.insert(markerStates,state) end
    local boardStates={}
    local function showEvacBoard(state,present,total)
        local text=EvacView.board(state,present,total)
        if boardStates[#boardStates]~=text then table.insert(boardStates,text) end
    end
    local pa,pb={UserId=-1},{UserId=-2}
    local members={[pa]=true,[pb]=true}
    local mission,previousMission={goal=5,cleared=5,crew=table.clone(members)},nil
    local a={root={Position=pos(0)},player=pa,character="a1"}
    local b={root={Position=pos(0)},player=pb,character="b1"}
    local chooseStay,chooseWait,chooseOutside,chooseSplit=false,false,false,false
    local task={wait=function(dt)
        now += dt
        if chooseWait then return end
        if not chooseStay then
            evacArmed = true
        elseif now<101 then
            StayVote.toggle(staying,{a,b},pa,staying.token,true,now,false)
            StayVote.toggle(staying,{a,b},pb,staying.token,true,now,false)
        end
    end}
    local function living()
        if chooseSplit then
            b.root.Position=pos(17)
            return {a,b}
        end
        if chooseOutside then
            b.root.Position=pos(now>=100.6 and now<101.4 and 17 or 0)
            return {a,b}
        end
        if now < 101 then return {a,b} end
        return {a}
    end
    local function inEvacuation(root) return root.Position.Magnitude<=9 end
    local function status(_,stage,_,_,deadline)
        assert((stage=="EXTRACT" and deadline==120) or (stage=="EXTRACTED" and deadline==130))
    end
''' + evacuation + r'''
    now=100
    local frozen=offerEvacuation(5)
    assert(frozen[pa] and not frozen[pb])
    assert(rosterEvents[1]=="-2+,-1+" and rosterEvents[2]=="-1+" and attrs.TZEvacRoster==nil)
    a.root.Position=pos(17)
    finishExtraction(5,frozen)
    assert(Mission.decode(attrs[Mission.ATTRIBUTE]).state=="ACHIEVED")
    assert(Mission.target(previousMission,members)==10)
    assert(noted[pa] and not noted[pb] and report==frozen and attrs.TZEvacConfirmedAt==now)
    local debrief=Debrief.decode(attrs[Debrief.ATTRIBUTE])
    assert(debrief.outcome=="EXTRACTED" and debrief.crew==1 and debrief.left==0 and debrief.mask==3)
    assert(debrief.evac=="NONE" and debrief.downs==1 and debrief.revives==1)
    assert(Debrief.tip(debrief,{extracted=true})=="BUILD" and Debrief.tip(debrief,{extracted=false})=="REGROUP")
    a.root.Position=pos(0)
    local missing=EvacView.missing(EvacView.encode({[-12]=false,[37]=true,[74]=false}),74)
    assert(#missing==1 and missing[1]==-12)
    assert(EvacView.state("EXTRACT",false,nil,nil,10,20,2.5)=="OPEN")
    local open=EvacView.state("EXTRACT",false,nil,nil,17.49,20,2.5)
    local late=EvacView.state("EXTRACT",false,nil,nil,17.50,20,2.5)
    assert(open=="OPEN" and EvacView.guide(open))
    assert(late=="LATE" and not EvacView.guide(late) and EvacView.segments(late,0,1,nil,17.5,2.5,false)==0)
    assert(EvacView.guide(EvacView.state("EXTRACT",true,19.5,nil,18,20,2.5)))
    assert(not EvacView.guide("CONFIRMED") and not EvacView.guide("OFF"))
    assert(EvacView.state("EXTRACT",true,nil,nil,10)=="ARMED")
    assert(EvacView.state("EXTRACT",true,10,nil,10.1)=="HOLD")
    assert(EvacView.segments("HOLD",2,2,10,10.1,2.5,false)==11)
    assert(EvacView.segments("ARMED",1,2,nil,10,2.5,false)==6)
    assert(EvacView.state("EXTRACTED",false,nil,10,10.1)=="CONFIRMED")
    assert(EvacView.state("EXTRACTED",false,nil,10,12)=="OFF")
    assert(#holdEvents==2 and holdEvents[1]<holdEvents[2] and now>=holdEvents[2])
    assert(attrs.IYSurvivalEvacHoldUntil==nil and not evacPrompt.Enabled and evacPad.Transparency==1)
    assert(table.concat(markerStates,",")=="OPEN,HOLD,HOLD,OFF")
    assert(boardStates[1]==EvacView.board("OPEN") and boardStates[2]==EvacView.board("HOLD"))
    assert(boardStates[#boardStates]==EvacView.board("OFF"))
    table.clear(markerStates)
    table.clear(boardStates)
    chooseStay=true
    now=100
    assert(not offerEvacuation(5) and now>102.5 and now<103.5)
    assert(lastEvacOutcome=="STAY" and lastEvacWave==5)
    assert(EvacView.continued(attrs[EvacView.STAY_RECEIPT],6,now))
    assert(not EvacView.continued(attrs[EvacView.STAY_RECEIPT],5,now))
    assert(not EvacView.continued(attrs[EvacView.STAY_RECEIPT],6,now+4))
    assert(EvacView.canArm(117.49,120,2.5) and not EvacView.canArm(117.5,120,2.5))
    assert(not EvacView.canArm(118,nil,2.5))
    assert(EvacView.stayLabel(true,false,0,1,nil,100,10,true)=="CONTINUER · EXTRACTION V10")
    assert(EvacView.stayLabel(false,true,2,2,101.5,100,10,false)=="CONTINUE IN 1.5s · UNDO")
    assert(attrs.TZStayToken==nil and attrs.TZEvacConfirmedAt==nil and not evacPrompt.Enabled and evacPad.Transparency==1)
    assert(table.concat(markerStates,",")=="OPEN,OFF")
    chooseWait=true
    table.clear(boardStates)
    now=100
    assert(not offerEvacuation(5) and now>=120)
    assert(#boardStates==3 and boardStates[1]==EvacView.board("OPEN")
        and boardStates[2]==EvacView.board("LATE") and boardStates[3]==EvacView.board("OFF"))
    chooseStay,chooseWait,chooseOutside=false,false,true
    table.clear(boardStates)
    now=100
    frozen=offerEvacuation(5)
    assert(frozen[pa] and frozen[pb])
    assert(#boardStates==5 and boardStates[1]==EvacView.board("OPEN")
        and boardStates[2]==EvacView.board("HOLD")
        and boardStates[3]==EvacView.board("ARMED",1,2) and boardStates[3]:find("1/2",1,true)
        and boardStates[4]==EvacView.board("HOLD") and boardStates[5]==EvacView.board("OFF"))
    chooseSplit,chooseOutside=true,false
    now=100
    assert(not offerEvacuation(5) and now>=120)
    assert(lastEvacOutcome=="SPLIT" and lastEvacWave==5 and lastEvacPresent==1 and lastEvacTotal==2)
    assert(attrs.TZEvacRoster==nil and not evacPrompt.Enabled)
end
print("PASS: extraction hold resets on departure; unanimous stay advances early without extracting")
do
    local Vote=require("../src/shared/SurvivalStayVote")
    local a,b={player="A",character="a1"},{player="B",character="b1"}
    local room=Vote.new(7,150)
    assert(not Vote.toggle(room,{a,b},"A",6,true,130,false))
    assert(not Vote.toggle(room,{a,b},"spectator",7,true,130,false))
    assert(not Vote.toggle(room,{a,b},"A",7,1,130,false))
    assert(Vote.toggle(room,{a,b},"A",7,true,130,false))
    assert(not Vote.toggle(room,{a,b},"A",7,true,130.4,false))
    assert(not Vote.toggle(room,{a,b},"A",7,false,130.1,false))
    local count,hold,advance=Vote.evaluate(room,{a,b},130.2,false)
    assert(count==1 and not hold and not advance)
    assert(Vote.toggle(room,{a,b},"B",7,true,131,false))
    count,hold,advance=Vote.evaluate(room,{a,b},131,false)
    assert(count==2 and hold==132.5 and not advance)
    assert(not select(3,Vote.evaluate(room,{a,b},132.499,false)))
    assert(Vote.toggle(room,{a,b},"B",7,false,132,false))
    assert(select(2,Vote.evaluate(room,{a,b},132.1,false))==nil)
    assert(Vote.toggle(room,{a,b},"B",7,true,132.5,false))
    assert(select(2,Vote.evaluate(room,{a,b},132.6,false))==134.1)
    assert(select(2,Vote.evaluate(room,{a},133,false))==134.5,"changing the cohort restarts confirmation")
    assert(room.votes.B==nil)
    assert(not select(3,Vote.evaluate(room,{a},135,true)),"arming the beacon takes precedence")
    assert(select(3,Vote.evaluate(room,{a},134.5,false)))
    assert(not Vote.toggle(room,{a},"A",7,false,150,false))
    assert(not select(3,Vote.evaluate(room,{a},150,false)))
    local closed=Vote.new(8,160)
    assert(not Vote.toggle(closed,{a},"A",8,true,158.5,false))
    assert(Vote.toggle(closed,{a},"A",8,true,158.4,false))
    assert(select(2,Vote.evaluate(closed,{a},158.6,false))==nil)
    local solo=Vote.new(8,160)
    assert(Vote.toggle(solo,{a},"A",8,true,151,false))
    assert(select(2,Vote.evaluate(solo,{a},151,false))==152.5)
    assert(select(2,Vote.evaluate(solo,{{player="A",character="a2"}},152.3,false))==nil)
    assert(solo.votes.A==nil)
    assert(not select(3,Vote.evaluate(solo,{},159,false)))
end
print("PASS: solo/co-op stay consensus, withdraw, stale/spectator rejection, cohort changes and extraction priority")
'''
module_service = (root / "src/server/SurvivalModuleService.luau").read_text(encoding="utf-8")
module_body = module_service[module_service.index("local Service = {}"):]
program += r'''
do
    local players={}
    local Players={GetPlayers=function() return players end}
    local ReplicatedStorage={}
    local endpoint
    local Instance={new=function()
        endpoint={OnServerEvent={Connect=function(_,fn) endpoint.fire=fn end}}
        return endpoint
    end}
    local state={IYSurvivalStage="PREPARE",IYSurvivalWave=2,IYSurvivalDeadline=150}
    local blocked=false
    local children={}
    local folder={GetChildren=function() return children end}
    local workspace={GetAttribute=function(_,key) return state[key] end,
        GetServerTimeNow=function() return now end, FindFirstChild=function() return folder end,
        Raycast=function() return blocked and {} or nil end}
    local function fighter(x,hp)
        local m=operator(x)
        function m.Character:GetAttribute(key) return m:GetAttribute(key) end
        local h=m.Character:FindFirstChildOfClass("Humanoid")
        h.Health=hp
        m.Character.Parent=folder
        m.Character:SetAttribute("IronYardSurvivalEnemy",true)
        return m.Character,h
    end
    local ModuleService=(function()
''' + module_body + r'''
    end)()
    local p=operator(1)
    function p.Character:GetAttribute(k) return p:GetAttribute(k) end
    players={p}
    p:SetAttribute("IYSurvivalMember",true)
    now=149
    ModuleService.start()
    ModuleService.offer(p,2)
    local serial=p:GetAttribute("IYSurvivalModuleOffer")
    endpoint.fire(p,serial-1,"COIL")
    endpoint.fire(p,serial,"WRONG")
    assert(p:GetAttribute("IYSurvivalModule")==nil)
    endpoint.fire(p,serial,"COIL")
    endpoint.fire(p,serial,"MEDIC")
    assert(p:GetAttribute("IYSurvivalModule")=="COIL")
    local source=fighter(0,0)
    local a,ah=fighter(3,10)
    local b,bh=fighter(6,80)
    local c,ch=fighter(9,80)
    children={source,c,b,a}
    blocked=true
    ModuleService.onHit(p,source,true)
    assert(ah.Health==10 and bh.Health==80)
    blocked=false
    ModuleService.onHit(p,source,true)
    assert(ah.Health==1 and bh.Health==62 and ch.Health==80)
    ModuleService.onHit(p,source,true)
    assert(ch.Health==80)
    ModuleService.reset(p)
    ModuleService.offer(p,2)
    local current=p:GetAttribute("IYSurvivalModuleOffer")
    now=150
    endpoint.fire(p,current,"FROST")
    assert(p:GetAttribute("IYSurvivalModule")==nil)
    now=148
    endpoint.fire(p,serial,"FROST")
    assert(p:GetAttribute("IYSurvivalModule")==nil)
    endpoint.fire(p,current,"FROST")
    ModuleService.onHit(p,b,false)
    assert(math.abs(Modules.slowedSpeed(10,149,b:GetAttribute("IYFrostUntil"))-7.2)<.00001)
    assert(Modules.slowedSpeed(10,149.5,b:GetAttribute("IYFrostUntil"))==10)
    now=149
    ModuleService.onHit(p,b,false)
    assert(b:GetAttribute("IYFrostUntil")==149.5)
    ModuleService.reset(p)
    ModuleService.offer(p,2)
    endpoint.fire(p,p:GetAttribute("IYSurvivalModuleOffer"),"MEDIC")
    p:SetAttribute("IYSurvivalArmor",55)
    ModuleService.waveClear(p)
    assert(p:GetAttribute("IYSurvivalArmor")==60)
    ModuleService.reset(p)
    ModuleService.offer(p,2)
    endpoint.fire(p,p:GetAttribute("IYSurvivalModuleOffer"),"PASS")
    assert(p:GetAttribute("IYSurvivalModule")=="PASS" and p:GetAttribute("IYSurvivalModuleOffer")==nil)

    -- A late reinforcement receives one choice per preparation, not two at once.
    local newcomer=operator(4)
    function newcomer.Character:GetAttribute(k) return newcomer:GetAttribute(k) end
    newcomer:SetAttribute("IYSurvivalMember",true)
    players={p,newcomer}
    state.IYSurvivalWave=6
    assert(not ModuleService.offerLate(p,6))
    ModuleService.markLate(newcomer)
    assert(ModuleService.offerLate(newcomer,6))
    assert(newcomer:GetAttribute(Modules.OFFER_SLOT)==Modules.slot(2))
    local firstLate=newcomer:GetAttribute("IYSurvivalModuleOffer")
    endpoint.fire(newcomer,firstLate,"FROST")
    assert(newcomer:GetAttribute(Modules.slot(2))=="FROST" and not ModuleService.offerLate(newcomer,6))
    state.IYSurvivalWave=7
    assert(ModuleService.offerLate(newcomer,7))
    assert(newcomer:GetAttribute(Modules.OFFER_SLOT)==Modules.slot(4))
    local secondLate=newcomer:GetAttribute("IYSurvivalModuleOffer")
    endpoint.fire(newcomer,secondLate,"FROST")
    assert(not newcomer:GetAttribute(Modules.slot(4)))
    endpoint.fire(newcomer,secondLate,"MEDIC")
    assert(newcomer:GetAttribute(Modules.slot(4))=="MEDIC")
    assert(not ModuleService.offerLate(newcomer,8))
    ModuleService.reset(newcomer)
    assert(not ModuleService.offerLate(newcomer,8))
    state.IYSurvivalWave=2
    players={p}

    local frost=operator(2)
    frost.Parent=Players
    frost:SetAttribute("IYSurvivalMember",true)
    frost:SetAttribute("IYSurvivalModule","FROST")
    p:SetAttribute("IYSurvivalModule","COIL")
    local center,centerHum=fighter(0,55)
    local near,nearHum=fighter(3,80)
    local frail,frailHum=fighter(7,12)
    local out,outHum=fighter(13,80)
    children={out,frail,center,near}
    now=170
    ModuleService.onHit(frost,center,false)
    ModuleService.onHit(p,center,false)
    assert(centerHum.Health==55 and center:GetAttribute("IYFrostUntil")==172.25)
    assert(nearHum.Health==52 and frailHum.Health==1 and outHum.Health==80)
    assert(p:GetAttribute("IYSurvivalComboUntil")==172 and frost:GetAttribute("IYSurvivalComboUntil")==172)
    -- Bypassing the recovery in the fixture must not re-arm the same chill token.
    p:SetAttribute("IYSurvivalCoilAt",nil)
    ModuleService.onHit(p,center,false)
    assert(nearHum.Health==52 and center:GetAttribute("IYFrostUntil")==172.25)
    now=174
    ModuleService.onHit(frost,center,false)
    frost.Parent=nil
    ModuleService.onHit(p,center,false)
    assert(nearHum.Health==52 and p:GetAttribute("IYSurvivalComboUntil")==172)
    assert(center:GetAttribute("IYFrostUntil")==175.5)

    ModuleService.reset(p)
    ModuleService.offer(p,2)
    local firstToken=p:GetAttribute("IYSurvivalModuleOffer")
    now=149
    endpoint.fire(p,firstToken,"FROST")
    assert(p:GetAttribute("IYSurvivalModule")=="FROST" and p:GetAttribute("IYSurvivalModuleSecondary")==nil)
    state.IYSurvivalWave=4
    ModuleService.offer(p,4)
    local secondToken=p:GetAttribute("IYSurvivalModuleOffer")
    endpoint.fire(p,firstToken,"COIL")
    endpoint.fire(p,secondToken,"FROST")
    assert(p:GetAttribute("IYSurvivalModuleSecondary")==nil)
    endpoint.fire(p,secondToken,"COIL")
    assert(p:GetAttribute("IYSurvivalModuleSecondary")=="COIL")
    local soloTarget,soloHum=fighter(0,55)
    local soloNeighbor,soloNeighborHum=fighter(2,80)
    children={soloTarget,soloNeighbor}
    p.Parent=Players
    now=180
    ModuleService.onHit(p,soloTarget,false)
    assert(soloNeighborHum.Health==80 and soloTarget:GetAttribute("IYFrostUntil")==181.5)
    now=180.2
    ModuleService.onHit(p,soloTarget,false)
    assert(soloHum.Health==55 and soloNeighborHum.Health==52 and soloTarget:GetAttribute("IYFrostUntil")==182.25)
    assert(p:GetAttribute("IYSurvivalComboUntil")>now)
    RunStats.finish({[p]=true},{[p]=true})
    local completed = Summary.decode(p:GetAttribute(Summary.ATTRIBUTE))
    assert(completed.extracted and completed.combos==2 and completed.pulse==5 and completed.frost==2)
    ModuleService.reset(p)
    assert(p:GetAttribute("IYSurvivalModule")==nil and p:GetAttribute("IYSurvivalModuleSecondary")==nil)
    state.IYSurvivalWave=4
    now=149
    ModuleService.offer(p,4)
    endpoint.fire(p,p:GetAttribute("IYSurvivalModuleOffer"),"MEDIC")
    p:SetAttribute("IYSurvivalArmor",0)
    ModuleService.waveClear(p)
    assert(p:GetAttribute("IYSurvivalArmor")==20)

    assert(Modules.pair("FROST","COIL")=="COLD" and Modules.pair("COIL","FROST")=="COLD")
    assert(Modules.pair("MEDIC","COIL")=="CAPACITOR" and Modules.pair("COIL","MEDIC")=="CAPACITOR")
    assert(Modules.pair("MEDIC","FROST")=="CRYO" and Modules.pair("FROST","MEDIC")=="CRYO")
    assert(not Modules.pair("COIL","COIL") and not Modules.pair("PASS","MEDIC") and not Modules.pair(nil,"FROST"))

    local engineer=operator(4)
    function engineer.Character:GetAttribute(k) return engineer:GetAttribute(k) end
    engineer:SetAttribute("IYSurvivalMember",true)
    engineer:SetAttribute("IYSurvivalModule","MEDIC")
    engineer:SetAttribute("IYSurvivalModuleSecondary","COIL")
    local kill=fighter(0,0)
    local other,otherHum=fighter(3,120)
    children={kill,other}
    state.IYSurvivalWave=6
    now=200
    engineer:SetAttribute("IYSurvivalArmor",40)
    ModuleService.onHit(engineer,kill,true)
    assert(otherHum.Health==102 and engineer:GetAttribute("IYSurvivalArmor")==40, "no build during prep")
    state.IYSurvivalStage="WAVE"
    engineer:SetAttribute("IYSurvivalArmor",60)
    now=204
    ModuleService.onHit(engineer,kill,true)
    assert(engineer:GetAttribute("TZBuildWaveSpent")==nil, "full armor must not consume the per-wave benefit")
    engineer:SetAttribute("IYSurvivalArmor",54)
    now=208
    ModuleService.onHit(engineer,kill,true)
    assert(engineer:GetAttribute("IYSurvivalArmor")==60 and engineer:GetAttribute("TZBuildAmount")==6)
    assert(engineer:GetAttribute("TZBuildWaveSpent")==6 and engineer:GetAttribute("TZBuildNotice")=="CAPACITOR")
    engineer:SetAttribute("IYSurvivalArmor",20)
    now=212
    ModuleService.onHit(engineer,kill,true)
    assert(engineer:GetAttribute("IYSurvivalArmor")==20, "cannot accrue armor twice in the same wave")
    state.IYSurvivalWave=7
    now=216
    blocked=true
    ModuleService.onHit(engineer,kill,true)
    assert(engineer:GetAttribute("IYSurvivalArmor")==20, "a pulse that hits nothing gives no armor")
    blocked=false
    ModuleService.onHit(engineer,kill,true)
    assert(engineer:GetAttribute("IYSurvivalArmor")==32 and engineer:GetAttribute("TZBuildWaveSpent")==7)

    local healer,member=operator(5)
    function healer.Character:GetAttribute(k) return healer:GetAttribute(k) end
    healer:SetAttribute("IYSurvivalMember",true)
    healer:SetAttribute("IYSurvivalModule","FROST")
    healer:SetAttribute("IYSurvivalModuleSecondary","MEDIC")
    member.humanoid.Health=82
    state.IYSurvivalWave=6
    now=250
    ModuleService.onHit(healer,kill,true)
    assert(member.humanoid.Health==82, "unchilled kills never heal")
    kill:SetAttribute("IYFrostUntil",now+1)
    healer:SetAttribute("IYSurvivalDowned",true)
    ModuleService.onHit(healer,kill,true)
    assert(member.humanoid.Health==82, "healing must not revive downed players")
    healer:SetAttribute("IYSurvivalDowned",nil)
    ModuleService.onHit(healer,kill,true)
    assert(member.humanoid.Health==96 and healer:GetAttribute("TZBuildNotice")=="CRYO")
    ModuleService.onHit(healer,kill,true)
    assert(member.humanoid.Health==96, "a second kill this wave never heals again")
    state.IYSurvivalWave=7
    now=252
    ModuleService.onHit(healer,kill,true)
    assert(member.humanoid.Health==96, "expired chill cannot proc")
    kill:SetAttribute("IYFrostUntil",now+1)
    ModuleService.onHit(healer,kill,true)
    assert(member.humanoid.Health==100 and healer:GetAttribute("TZBuildAmount")==4)
    RunStats.finish({[engineer]=true,[healer]=true},{})
    assert(Summary.decode(engineer:GetAttribute(Summary.ATTRIBUTE)).combos==2)
    assert(Summary.decode(healer:GetAttribute(Summary.ATTRIBUTE)).combos==2)
    ModuleService.reset(healer)
    assert(healer:GetAttribute("TZBuildWaveSpent")==nil and healer:GetAttribute("TZBuildNotice")==nil)
end
print("PASS: three module pairs; solo/co-op cold surge, capacitor and cryo gates, exact caps, wave renewal and reset")
'''
gate_src = (root / "src/server/SurvivalGate.luau").read_text(encoding="utf-8")
gate_state = gate_src[gate_src.index("local function refreshDisplay("):gate_src.index("function Gate.build(")]
program += r'''
do
    local Layout=require("../src/shared/SurvivalGatePlan")
    local Deck=require("../src/shared/LoadingDeckPlan")
    local parts=Layout.sections()
    local side,lintel=parts[1],parts[3]
    assert(side.x-side.w/2==-32 and side.x+side.w/2==-5.5)
    assert(parts[2].x-parts[2].w/2==5.5 and parts[2].x+parts[2].w/2==32)
    assert(lintel.y-lintel.h/2==11 and lintel.y+lintel.h/2==16)
    -- Clear straight line through the gap and between the two known fixtures at x=-10/+13.
    assert(-10+14/2==-3 and Deck.x-Deck.width/2==4.5)
    assert(Layout.WIDTH/2>1.6 and Layout.HEIGHT>5)
    assert(Layout.inClosingZone(8.5,3,5.5) and not Layout.inClosingZone(8.501,3,5.5))
    assert(not Layout.inClosingZone(0,3,-5.51) and not Layout.inClosingZone(0,14.01,0))
    local shutter={CanCollide=true,CanQuery=true,Transparency=0}
    local shadow=shutter
    local signal,Gate,amber,cyan={},{},1,2
    local AMBER,CYAN=amber,cyan
    local CIRCUITS,UNPOWERED={3,4},5
    local relayMask,indicators=0,{{part={},circuit=1},{part={},circuit=2}}
    local open,wanted,polling,occupied=false,false,false,true
    local queued
    local task={spawn=function(fn) queued=fn end,wait=function() occupied=false end}
    local actor={Position={X=0,Y=3,Z=61}}
    local character={FindFirstChild=function() return occupied and actor or nil end}
    local Players={GetPlayers=function() return {{Character=character}} end}
    local attr,plate,artState
    local setShutterArt
    local function setPlate(value) plate=value end
    local workspace={SetAttribute=function(_,_,value) attr=value end}
''' + gate_state + r'''
    for _,mounted in ipairs({false,true}) do
        local marks=Layout.markers(mounted)
        assert(#marks==4)
        local pairsByFace={}
        for _,mark in ipairs(marks) do
            assert(math.abs(mark.x)-.115>Layout.WIDTH/2)
            assert(math.abs(mark.z)-.08>Layout.THICKNESS/2)
            local face=mark.z>0 and 1 or -1
            pairsByFace[face]=(pairsByFace[face] or 0)+mark.circuit
            assert((mark.x*face<0)==(mark.circuit==1))
        end
        assert(pairsByFace[-1]==3 and pairsByFace[1]==3)
    end
    assert(not Gate.setPowered(false,1) and plate=="RELAIS B REQUIS / RELAY B NEEDED")
    assert(indicators[1].part.Color==3 and indicators[2].part.Color==5)
    assert(not Gate.setPowered(false,2) and plate=="RELAIS A REQUIS / RELAY A NEEDED")
    assert(indicators[1].part.Color==5 and indicators[2].part.Color==4)
    assert(Gate.setPowered(true,3) and attr and not shutter.CanCollide and not shutter.CanQuery)
    assert(shutter.Transparency==1 and not shadow.CastShadow and signal.Color==cyan)
    assert(plate=="PASSAGE OUVERT / OPEN")
    assert(not Gate.setPowered(false,0) and attr and queued and plate=="DÉGAGEZ / KEEP CLEAR")
    assert(signal.Color==amber and not shutter.CanCollide and not shutter.CanQuery)
    queued()
    assert(not attr and shutter.CanCollide and shutter.CanQuery and shutter.Transparency==0)
    assert(shadow.CastShadow and signal.Color==amber and plate=="2 RELAIS REQUIS / 2 RELAYS")
    setShutterArt=function(value) artState=value end
    assert(Gate.setPowered(true,3) and artState==true)
    assert(not shutter.CanCollide and not shutter.CanQuery and shutter.Transparency==1)
    assert(Gate.setPowered(false,0) and artState==false)
    assert(shutter.CanCollide and shutter.CanQuery and shutter.Transparency==1 and not shutter.CastShadow)
end
print("PASS: warehouse gate shows the missing relay, stays passable while occupied and syncs both shutter variants")
'''
fracture_src=(root / "src/server/SurvivalFracture.luau").read_text(encoding="utf-8")
fracture_body=fracture_src[fracture_src.index("local function floorPoint("):]
program += r'''
do
    local Map=require("../src/shared/SurvivalMapPlan")
    assert(#Map.SECTORS==6 and #Map.POCKETS==6)
    local ids={}
    for _,a in ipairs(Map.POCKETS) do
        assert(Map.clearPocket(a) and not ids[a.id])
        ids[a.id]=true
        for _,b in ipairs(Map.POCKETS) do
            if a~=b then assert(not Map.overlaps(a,b.x-b.w/2,b.x+b.w/2,b.z-b.d/2,b.z+b.d/2)) end
        end
    end
    assert(not Map.clearPocket({x=0,z=61,w=1,d=1}))
    assert(not Map.clearPocket({x=0,z=149,w=4,d=4}))
    assert(not Map.clearPocket({x=135,z=54,w=10,d=8}))
    assert(Plan.fractureContains(6.5,0,0) and not Plan.fractureContains(6.501,0,0))
    assert(not Plan.fractureContains(0,4.501,0))
    assert(not Plan.fractureSeparated(15.99,0) and Plan.fractureSeparated(16,0))
    assert(Plan.fractureRange(7) and Plan.fractureRange(35) and not Plan.fractureRange(36))
    local function v(x,y,z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},{
            __add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
            __sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
        })
    end
    local Vector3={new=v}
    local Enum={RaycastFilterType={Include="Include"}}
    local RaycastParams={new=function() return {} end}
    local Fracture={}
    local floor=true
    local warning,danger
    local workspace={FindFirstChild=function() return {} end,
        SetAttribute=function(_,key,value)
            if key==Plan.BOSS_DANGER_ATTRIBUTE then danger=value else warning=value end
        end,
        Raycast=function(_,from,offset,params)
            if params.FilterType=="Include" then
                return floor and {Normal=v(0,1,0),Position=v(from.X,0,from.Z)} or nil
            end
            return nil
        end}
    local marks={}
    local function makeMarker(_,point)
        local m={point=point,Destroy=function(self) self.dead=true end}
        table.insert(marks,m)
        return m
    end
    local function target(x,y,z,protection)
        return {root={Position=v(x,y,z)},character={GetAttribute=function() return protection end},
            player={},humanoid={Health=100}}
    end
    local a,b,protected,upper=target(10,3,0),target(-13,3,0),target(-13,3,1,5),target(-13,12,0)
    local team={a,b,protected,upper}
    local hits={}
    local rescue={isDown=function() return false end,hit=function(_,t,damage) hits[t]=(hits[t] or 0)+damage end}
    local enemy={root={Position=v(0,3.8,0)},head={Position=v(0,4.6,0)},sight={},spec={fracture=34},
        attackAt=0,model={Parent={},SetAttribute=function() end},humanoid={Health=250,MoveTo=function() end}}
''' + fracture_body.removesuffix("return Fracture\n") + r'''
    assert(not Fracture.update(enemy,team,a,false,0,rescue))
    assert(Fracture.update(enemy,team,a,true,0,rescue) and #marks==2 and warning==Plan.FRACTURE_WINDUP)
    assert(Plan.localDanger(danger,1,10,3,0)=="F" and Plan.localDanger(danger,1,-13,3,0)=="F")
    assert(not Plan.localDanger(danger,1,20,3,0) and not Plan.localDanger(danger,1,-13,12,0))
    assert(not Plan.localDanger(danger,Plan.FRACTURE_WINDUP,-13,3,0))
    a.root.Position=v(20,3,0)
    assert(Fracture.update(enemy,team,a,true,1,rescue) and next(hits)==nil)
    assert(Fracture.update(enemy,team,a,true,2,rescue))
    assert(not hits[a] and hits[b]==34 and not hits[protected] and not hits[upper])
    assert(marks[1].dead and marks[2].dead and not danger)
    assert(not Fracture.update(enemy,team,a,true,3,rescue))
    floor=false
    assert(not Fracture.update(enemy,{a},a,true,9,rescue))
    floor=true
    assert(Fracture.update(enemy,{a},a,true,10,rescue) and #marks==3)
    enemy.humanoid.Health=0
    assert(Fracture.update(enemy,{a},a,true,12,rescue) and not hits[a] and marks[3].dead)
end
print("PASS: six protected-route sectors; Phaser fixed warning, solo and co-op, cooldown, vertical evasion and cancellation")
'''
shock_src = (root / "src/server/SurvivalShockwave.luau").read_text(encoding="utf-8")
shock_body = shock_src[shock_src.index("function Shockwave.update("):]
program += r'''
do
    for wave=1,20 do
        for crew=1,8 do
            local spec=Plan.forWave(wave,crew)
            local count,phasers=0,0
            for i=1,spec.enemies do
                local e=Plan.enemyFor(wave,i,spec)
                if e.kind=="BREAKER" then count+=1;assert(i==5 and e.shockwave and e.speed<spec.speed) end
                if e.kind=="PHASER" then phasers+=1;assert(i==5 and e.fracture and not e.shockwave) end
            end
            assert(count==(wave%10==5 and 1 or 0))
            assert(phasers==(wave%10==0 and 1 or 0))
        end
    end
    local Shockwave={}
    local function v(x,y,z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},{
            __add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
            __sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
        })
    end
    local Vector3={new=v}
    local Enum={RaycastFilterType={Include="Include"}}
    local RaycastParams={new=function() return {} end}
    local floor=true
    local danger
    local workspace={FindFirstChild=function() return {} end,SetAttribute=function(_,key,value) if key==Plan.BOSS_DANGER_ATTRIBUTE then danger=value end end,Raycast=function(_,from,offset,params)
        if params.FilterType=="Include" then return floor and {Normal=v(0,1,0),Position=v(from.X,0,from.Z)} or nil end
        return offset.Z>3 and {} or nil
    end}
    local labels={}
    local enemy={root={Position=v(0,3.8,0)},sight={},spec={shockwave=32},attackAt=0,
        model={Parent={},SetAttribute=function(_,k,val) labels[k]=val end},
        humanoid={Health=243,MoveTo=function() end}}
    local marker
    local function mark(_,point)
        marker={point=point,Destroy=function(self) self.dead=true end}
        return marker
    end
    local list={}
    local rescue={hit=function(_,t,damage) assert(damage==32); list[t.player]=true end,
        isDown=function(_,p) return p=="down" end}
    local function member(name,x,y,z,shield)
        return {player=name,root={Position=v(x,y,z)},humanoid={Health=100},
            character={GetAttribute=function() return shield end}}
    end
    local update=(function()
''' + shock_body + r'''
    end)().update
    local best=member("hit",5,3,0)
    local exit=member("exit",2,3,0)
    local team={best,exit,member("wall",0,3,4),member("up",0,10,0),
        member("shield",2,3,0,110),member("down",2,3,0)}
    floor=false
    assert(not update(enemy,team,best,true,100,rescue))
    floor=true
    assert(update(enemy,team,best,true,100,rescue))
    assert(Plan.localDanger(danger,100,0,3,0)=="B")
    assert(not Plan.localDanger(danger,100,0,15,0) and not Plan.localDanger(danger,100,100,3,0))
    assert(not Plan.localDanger(danger,100+Plan.SHOCK_WINDUP,0,3,0))
    assert(marker.point.Y==0 and labels.IYAttackWindupUntil==101.35)
    exit.root.Position=v(10.01,3,0)
    assert(update(enemy,team,best,true,101.34,rescue) and next(list)==nil)
    enemy.root.Position=v(40,3.8,0)
    assert(update(enemy,team,best,true,101.35,rescue))
    assert(marker.dead and list.hit and not list.exit and not list.wall and not list.up and not list.shield and not list.down)
    enemy.root.Position=v(0,3.8,0)
    assert(not update(enemy,team,best,true,105.34,rescue))
    assert(update(enemy,team,best,true,105.35,rescue))
    enemy.humanoid.Health=0
    table.clear(list)
    assert(update(enemy,team,best,true,107,rescue) and marker.dead and next(list)==nil)
end
print("PASS: one wave-five breaker, fixed telegraph, cover and range, expiry and cancellation")
'''
program += r'''
do
    RunStats.resetTeam()
    local d,r=RunStats.rescues()
    assert(d==0 and r==0)
    local x=operator(1)
    local y=operator(2)
    local spectator=operator(3)
    for _=1,8 do RunStats.confirmKill(x,"WALKER") end
    RunStats.confirmKill(x,"BREAKER")
    RunStats.confirmKill(x,"PHASER")
    RunStats.waveCleared()
    RunStats.waveCleared()
    local kills,cleared,breakers,phasers=RunStats.teamProgress()
    assert(kills==10 and cleared==2 and breakers==1 and phasers==1)
    RunStats.note(x,"downs")
    RunStats.note(x,"relays",1)
    RunStats.note(x,"defenses",2)
    RunStats.note(x,"beaconArmor",26)
    RunStats.note(y,"revives",2)
    d,r=RunStats.rescues()
    assert(d==1 and r==1,"one confirmation event; personal tally still has amount")
    RunStats.note(y,"combos",1)
    assert(x:GetAttribute(Summary.ATTRIBUTE)==nil)
    RunStats.finish({[x]=true,[y]=true},{[y]=true})
    local a=Summary.decode(x:GetAttribute(Summary.ATTRIBUTE))
    local b=Summary.decode(y:GetAttribute(Summary.ATTRIBUTE))
    assert(a.kills==10 and a.relays==1 and not a.extracted)
    assert(a.defenses==2 and a.beaconArmor==26 and Summary.defenseLine(a,true)=="Défenses activées : 2 · +26 armure distribuée")
    assert(b.defenses==0 and b.beaconArmor==0 and not Summary.defenseLine(b,true))
    local legacy=Summary.decode("1,2,3,4,0,0,0,0")
    assert(legacy.extracted and legacy.kills==2 and legacy.defenses==0 and legacy.beaconArmor==0)
    assert(not Summary.decode("0,0,0,0,0,0,0,0,1"))
    assert(b.revives==2 and b.combos==1 and b.extracted and Summary.feature(b)=="combos")
    assert(spectator:GetAttribute(Summary.ATTRIBUTE)==nil)
    RunStats.reset(x)
    assert(x:GetAttribute(Summary.ATTRIBUTE)==nil)
    RunStats.finish({[x]=true},nil)
    a=Summary.decode(x:GetAttribute(Summary.ATTRIBUTE))
    assert(a.kills==0 and a.relays==0 and not a.extracted and not Summary.feature(a))
    assert(RunStats.teamProgress()==10,"resetting or replacing one crew member must not erase team history")
    RunStats.resetTeam()
    kills,cleared,breakers,phasers=RunStats.teamProgress()
    assert(kills==0 and cleared==0 and breakers==0 and phasers==0)
    assert(not Summary.decode("0,1,2") and not Summary.decode("1,2,-3,4,0,0,0,0"))
end
print("PASS: run report is isolated, honest about extraction, and reset per run")
'''
program += r'''
do
    local Debrief=require("../src/shared/SurvivalDebriefPlan")
    local function case(reason,boss,evac,evacWave,crew,downs,revives,mask)
        return Debrief.decode(Debrief.encode(reason,8,7,mask,boss,evac,evacWave,crew,downs,revives))
    end
    local late=case("TIMEOUT",nil,"NONE",0,2,0,0,3)
    assert(late.left==7 and late.outcome=="TIMEOUT" and Debrief.tip(late,{})=="CLOCK")
    assert(Debrief.tip(case("TEAM_DOWN","BREAKER","SPLIT",5,2,3,1,1),{})=="BREAKER")
    assert(Debrief.tip(case("TEAM_DOWN","PHASER","STAY",5,2,3,1,1),{})=="PHASER")
    assert(Debrief.tip(case("TEAM_DOWN",nil,"SPLIT",5,2,3,1,1),{})=="REGROUP")
    assert(Debrief.tip(case("TEAM_DOWN",nil,"STAY",5,2,3,1,1),{})=="RESCUE")
    assert(Debrief.tip(case("TEAM_DOWN",nil,"STAY",5,1,0,0,1),{})=="GRID")
    assert(not Debrief.decode("0,TEAM_DOWN,8,0,1,NONE,NONE,0,1,0,0"))
    assert(not Debrief.decode("1,EXTRACTED,8,2,1,NONE,NONE,0,1,0,0"))
    assert(Debrief.evacMiss(nil,false,false,0,2)=="UNARMED")
    assert(Debrief.evacMiss(nil,false,true,1,2)=="SPLIT")
    assert(Debrief.evacMiss(nil,false,true,2,2)=="HOLD")
    assert(Debrief.evacMiss(nil,true,false,0,2)=="STAY")
    assert(Debrief.evacMiss(nil,false,true,1,0)=="NO_CREW")
    local count=Debrief.decode(Debrief.encode("TEAM_DOWN",10,2,3,nil,"SPLIT",5,0,4,2,51,9,1,0,1,2))
    assert(Debrief.lastWindow(count,true)=="Vague 5 : 1/2 dans le cercle, dernier relevé")
    assert(Debrief.lastWindow(count,false)=="Wave 5: 1/2 in the ring at last check")
    assert(not Debrief.decode("3,TEAM_DOWN,10,2,3,NONE,SPLIT,5,0,4,2,51,9,1,0,2,2"))
    local old=Debrief.decode("2,TEAM_DOWN,10,2,3,NONE,SPLIT,5,0,4,2,51,9,1,0")
    assert(Debrief.lastWindow(old,false)=="Wave 5: Squad not together")
    local wiped=Debrief.decode(Debrief.encode("TEAM_DOWN",5,0,1,nil,"NO_CREW",5,0,1,0))
    assert(Debrief.lastWindow(wiped,true)=="Vague 5 : Plus de survivant disponible")
    local facts=Debrief.decode(Debrief.encode("TEAM_DOWN",10,2,3,"PHASER","STAY",5,0,4,2,51,9,1,0))
    assert(facts.kills==51 and facts.cleared==9 and facts.breakers==1 and facts.phasers==0)
    local first,second=Debrief.teamLines(facts,true)
    assert(first=="Équipe · 9 vagues · 51 élim. · 2/2 relais" and second=="2 secours réussis · Brise-quai ×1")
    assert(Debrief.lastWindow(facts,true)=="Vague 5 : Équipe restée par choix")
    facts.evac="SPLIT"
    assert(Debrief.lastWindow(facts,false)=="Wave 5: Squad not together")
    facts.outcome="EXTRACTED"
    assert(not Debrief.lastWindow(facts,true))
    assert(not Debrief.decode("2,TEAM_DOWN,8,2,1,BREAKER,NONE,0,1,0,0,0,7,1,0"))
    local legacy=Debrief.decode("1,TEAM_DOWN,8,2,1,NONE,NONE,0,1,0,0")
    assert(legacy and not legacy.kills and Debrief.teamLines(legacy,true)=="")
end
print("PASS: factual outcome, verified boss, no missed-extraction advice after a stay vote")
'''
replay_src = (root / "src/server/SurvivalReplay.luau").read_text(encoding="utf-8")
replay_body = replay_src[replay_src.index("local Replay = {}"):]
program += r'''
do
    local attrs,departure={}
    local View=require("../src/shared/SurvivalReplayView")
    local workspace={GetServerTimeNow=function() return now end,SetAttribute=function(_,k,v) attrs[k]=v end}
    local Players={}
    local a,b,spectator=operator(1),operator(2),operator(3)
    a.Parent,b.Parent,spectator.Parent=Players,Players,Players
    local task={wait=function(dt)
        now += dt
        if departure and now>=departure then b.Parent=nil end
    end}
    local Replay=(function()
''' + replay_body + r'''
    end)()
    local function view() return View.decode(attrs[View.ATTRIBUTE]) end
    now=100
    assert(Replay.open({[a]=true},10)==110 and view().nextAt==110)
    local first=view().token
    assert(not Replay.vote(spectator,first,true) and not Replay.vote(a,first,"true"))
    assert(Replay.vote(a,first,true) and not Replay.vote(a,first,true))
    assert(view().total==1 and view().ready==1 and view().nextAt==106)
    now=105
    assert(Replay.vote(a,first,false) and view().nextAt==110 and view().ready==0)
    assert(a:GetAttribute(View.VOTE_ATTRIBUTE)==nil and not Replay.vote(a,first,false))
    assert(Replay.vote(a,first,true) and view().nextAt==107)
    now=107
    assert(not Replay.vote(a,first,false))
    Replay.waitForNext()
    assert(now==107 and attrs[View.ATTRIBUTE]==nil and a:GetAttribute(View.VOTE_ATTRIBUTE)==nil)
    assert(not Replay.vote(a,first,true))

    now=200
    Replay.open({[a]=true,[b]=true},10)
    local second=view().token
    assert(second~=first and not Replay.vote(a,first,true) and Replay.vote(a,second,true) and view().nextAt==210)
    Replay.waitForNext()
    assert(now>=210 and now<210.21)

    now,departure=300,307
    Replay.open({[a]=true,[b]=true},10)
    assert(Replay.vote(a,view().token,true))
    Replay.waitForNext()
    assert(now>=309 and now<309.42)

    now,departure,b.Parent=400,nil,Players
    Replay.open({[a]=true,[b]=true},10)
    local third=view().token
    assert(Replay.vote(b,third,true) and Replay.vote(a,third,true) and view().nextAt==406)
    now=403
    assert(Replay.vote(b,third,false) and view().nextAt==410 and view().ready==1)
    now=409
    assert(Replay.vote(b,third,true) and view().nextAt==410,"never lengthen the automatic break")
    Replay.waitForNext()
    assert(now>=410 and now<410.21)
    assert(not View.decode("4,7,5,109.000,110.000") and not View.decode("4,5,5,112.000,110.000"))
end
print("PASS: minimum debrief, reversible ready votes, late unanimity, fixed deadline, stale and spectator votes")
'''
program += r'''
do
    local Scenario=require("../src/shared/SurvivalStudioScenario")
    local expected={MODULES=2,BUILD=4,ASSAULT=5,FRACTURE=10,EXTRACTION=5,RESCUE=1,PINCER=7,STATIONS=2,DEFENSES=5}
    for name,wave in pairs(expected) do
        assert(Scenario.select(false,name,2)==nil and Scenario.select(nil,name,2)==nil)
        local scenario=Scenario.select(true,name,2)
        assert(scenario.wave==wave and scenario.minimum==2 and scenario.name==name)
        local p=operator(1)
        Scenario.seed(p,scenario)
        assert(p:GetAttribute("IYSurvivalLastClearedWave")==wave-1)
        assert(p:GetAttribute("IYSurvivalModule")==scenario.first)
        assert(p:GetAttribute("IYSurvivalModuleSecondary")==scenario.second)
        assert(p:GetAttribute("IYSurvivalPoints")==scenario.points)
    end
    assert(not Scenario.select(true,"LIVE",1) and not Scenario.select(true,{},1))
    assert(Scenario.select(true,"EXTRACTION",99).minimum==1)
    assert(Scenario.select(true,"RESCUE",1).minimum==2 and Scenario.select(true,"RESCUE",1).rescue)
    assert(Scenario.select(true,"ASSAULT",1).extract==nil)
    assert(Scenario.select(true,"EXTRACTION",1).extract==true)
    local test=Scenario.select(true,"DEFENSES",2)
    local first,second=operator(1),operator(2)
    Scenario.seed(first,test,1)
    Scenario.seed(second,test,2)
    assert(first:GetAttribute("IYSurvivalArmor")==24 and second:GetAttribute("IYSurvivalArmor")==52)
    assert(not test.first and not test.second and test.points==0)
end
print("PASS: named Studio scenarios do not activate outside Studio")
do
    local Grid=require("../src/shared/SurvivalGridView")
    for first=1,2 do
        local other=3-first
        local one=Plan.activateRelay(0,first)
        local two=Plan.activateRelay(one,other)
        assert(one==first and two==3 and Plan.activateRelay(one,first)==one)
        assert(Plan.supplyPrice("AID",one)==200 and Plan.supplyPrice("ARMOR",one)==350)
        assert(Plan.supplyPrice("AID",two)==150 and Plan.supplyPrice("ARMOR",two)==250)
        local p=Grid.encode(first,one,100.002)
        assert(Grid.decode(p,one,101)==first and not Grid.decode(p,two,101))
        assert(not Grid.decode(p,one,99) and not Grid.decode(p,one,104.1))
        assert(Grid.notice("RELAY",first,one,false,false)=="HANDOFF")
        assert(Grid.notice("RESCUE",first,one,false,false)==nil)
        assert(Grid.decode(Grid.encode(other,two,105),3,105)==other)
        assert(Grid.notice(nil,other,3,true,true)=="PASSAGE")
        assert(Grid.notice(nil,other,3,true,false)=="OPEN")
        assert(Grid.notice(nil,other,3,false,false)=="GRID")
        assert(Grid.notice("FIELD_AID",other,3,true,true)==nil)
        assert(Grid.notice("EXTRACT",other,3,true,true)==nil)
    end
    assert(not Grid.decode("2:1:100.000",1,101))
    assert(Grid.powered(3,true,true) and not Grid.powered(0,true,true))
    assert(not Grid.powered(3,true,false) and not Grid.powered(3,false,true))
    assert(Grid.rungs(0,false)==1 and Grid.rungs(.4,false)==3 and Grid.rungs(1,false)==4)
    assert(Grid.rungs(0,true)==4 and Grid.rungs(nil,false)==4)
end
print("PASS: relay order, truthful passage, priority and reduced-motion inlays")

'''
art_source = (root / "src/server/SurvivalEnemyArt.luau").read_text(encoding="utf-8")
art_body = art_source[art_source.index("local Art = {}"):]
program += r'''
do
    local Plan=require("../src/shared/SurvivalEnemyArtPlan")
    assert(Plan.calibrationScale(4,4,4,0,0,0,1)==1)
    assert(Plan.calibrationScale(8,8,8,0,0,0,1)==2)
    assert(not Plan.calibrationScale(4,5,4,0,0,0,1))
    assert(not Plan.calibrationScale(4,4,4,0,0,0,-1))
    assert(not Plan.calibrationScale(4,4,4,.2,0,0,1))
    assert(not Plan.validPiece(.01,2,2,0,0,0))
    assert(not Plan.validPiece(1,2,2,0,2,0))
    local function object(class)
        local item={children={},attrs={},Transparency=0,Archivable=true}
        function item:IsA(k) return class==k or k=="BasePart" and class=="MeshPart" end
        function item:FindFirstChild(name) return self.children[name] end
        function item:GetChildren() local list={}; for _,c in pairs(self.children) do table.insert(list,c) end; return list end
        function item:GetDescendants() return self:GetChildren() end
        function item:GetAttribute(k) return self.attrs[k] end
        function item:SetAttribute(k,v) self.attrs[k]=v end
        function item:Destroy() self.dead=true end
        return item
    end
    local function vector(x,y,z)
        return setmetatable({X=x,Y=y,Z=z},{__mul=function(a,s) return vector(a.X*s,a.Y*s,a.Z*s) end})
    end
    local function cf(p)
        return setmetatable({Position=p,X=p.X,Y=p.Y,Z=p.Z,Rotation=true},{__mul=function(a) return a end})
    end
    local CFrame={new=cf}
    local typeof=function(a) return type(a)=="table" and a.Rotation and "CFrame" or type(a) end
    local ServerStorage=object("Folder")
    local cloneCount=0
    local Instance={new=object}
    local Art=(function()
''' + art_body + r'''
    end)()
    local rig,root,entry=object("Model"),object("Folder"),object("Folder")
    root.children.WALKER,ServerStorage.children.TZ_EnemyArt=entry,root
    entry:SetAttribute("TZArtVersion",1)
    local missing,missingName
    for _, plan in ipairs(Plan.PARTS) do
        local limb,bucket,mesh=object("MeshPart"),object("Folder"),object("MeshPart")
        limb.CFrame,limb.CanCollide,limb.Name=cf(vector(0,0,0)),true,plan[2]
        mesh.MeshId,mesh.Size="allowed-test-id",vector(1,1,1)
        mesh:SetAttribute("TZLimbOffset",cf(vector(0,0,0)))
        function mesh:Clone()
            cloneCount+=1
            local clone=object("MeshPart")
            clone.Size=self.Size
            return clone
        end
        rig.children[plan[2]],entry.children[plan[2]],bucket.children.mesh=limb,bucket,mesh
        missing,missingName=bucket,plan[2]
    end
    entry.children[missingName]=nil
    assert(not Art.mount(rig,"WALKER",1) and cloneCount==0 and rig.children.Torso.Transparency==0)
    assert(rig:GetAttribute("TZVisualState")=="NATIVE_FALLBACK")
    entry.children[missingName]=missing
    assert(Art.mount(rig,"WALKER",1) and cloneCount==6)
    assert(rig:GetAttribute("TZVisualState")=="MOUNTED")
    assert(rig.children.Torso.Transparency==1 and rig.children.Torso.CanCollide)
    local fin,prism=object("BasePart"),object("BasePart")
    fin.Name,prism.Name="Phaser quartz fin","Phaser chest prism"
    rig.children.fin,rig.children.prism=fin,prism
    assert(not Art.mount(rig,"PHASER",1.20))
    assert(fin.Transparency==0 and prism.Transparency==0)
    root.children.PHASER=entry
    assert(Art.mount(rig,"PHASER",1.20) and cloneCount==12)
    assert(rig.children.Torso.CanCollide and fin.Transparency==1 and prism.Transparency==1)
end
print("PASS: calibrated enemy rigs mount atomically, retaining native collision and Phaser fallback")
'''
obj_src=(root / "src/server/SurvivalObjectiveArt.luau").read_text(encoding="utf-8")
obj_body=obj_src[obj_src.index("local Art={}"):]

program += r'''
do
    local Plan=require("../src/shared/SurvivalObjectivePlan")
    local function object(class)
        local item={children={},attrs={},Transparency=0,Archivable=true}
        function item:IsA(k) return class==k end
        function item:FindFirstChild(name) return self.children[name] end
        function item:GetDescendants() return {} end
        function item:GetAttribute(k) return self.attrs[k] end
        function item:Destroy() self.dead=true end
        return item
    end
    local axis={Dot=function() return 1 end}
    local Vector3={yAxis=axis,xAxis=axis}
    local Enum={Material={Neon="Neon"}}
    local Color3={fromRGB=function(r,g,b) return r..","..g..","..b end}
    local cf=setmetatable({UpVector=axis,RightVector=axis,X=0,Y=2,Z=0},{__mul=function(a) return a end})
    local ServerStorage=object("Folder")
    local Instance={new=object}
    local Art=(function()
''' + obj_body + r'''
    end)()
    local parent,registry,entry=object("Folder"),object("Folder"),object("Folder")
    ServerStorage.children.TZ_ObjectiveArt=registry
    registry.children.RELAY=entry
    entry.attrs.TZArtVersion=1
    local clones={}
    local function fixture(size,center)
        local v=object("MeshPart")
        v.MeshId,v.Size,v.CFrame="authorized-fixture",size,center
        function v:Clone()
            local replica=object("MeshPart")
            replica.CFrame=self.CFrame
            table.insert(clones,replica)
            return replica
        end
        return v
    end
    entry.children.BODY=fixture({X=2.36,Y=4,Z=1.6},cf)
    assert(not Art.mount("RELAY",parent,cf) and #clones==0)
    entry.children.LENS=fixture({X=.46,Y=.235,Z=.036},
        setmetatable({UpVector=axis,RightVector=axis,X=-.4,Y=2.4,Z=-.807},getmetatable(cf)))
    local apply=Art.mount("RELAY",parent,cf)
    assert(apply and #clones==2 and clones[1].Transparency==1 and not clones[2].CanQuery)
    apply("OPEN")
    assert(clones[1].Transparency==0 and clones[2].Color=="255,195,103")
    apply("ARMED")
    assert(clones[2].Color=="88,228,199" and not clones[1].CanCollide)
    apply("HOLD")
    assert(clones[2].Color=="199,255,234")
    apply("OFF")
    assert(clones[1].Transparency==1 and clones[2].Transparency==1)
    assert(not Plan.validPiece("RELAY","BODY",2.3,4,1.5,50,2,0))
    assert(not Plan.validPiece("RELAY","BODY",2.3,3,1.5,0,2,0))
end
print("PASS: objective mounting is atomic; visible states, colors and no-collision contracts hold")
'''
shop = director[director.index("local function createStation("):director.index("local function createStations()")]
program += r'''
do
    local Theme=require("../src/shared/SurvivalObjectivePlan")
    local StationOffer=require("../src/shared/SurvivalStationOffer")
    local RackOffer=require("../src/shared/SurvivalRackOffer")
    local RackSign=require("../src/shared/SurvivalRackSign")
    assert(Theme.validPiece("AID","BODY",4.34,3,1.995,0,1.5,0))
    assert(Theme.validPiece("ARMOR","BODY",4.35,3,2.068,0,1.5,0))
    assert(Theme.validPiece("SUPPLY","BODY",4.36,3,2.068,0,1.5,0))
    assert(not Theme.validPiece("SUPPLY","BODY",4.75,3,1.9,0,1.5,0))
    local function v(x,y,z)
        return setmetatable({X=x,Y=y,Z=z},{__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end})
    end
    local Vector3={new=v}
    local CFrame={new=function(v) return {Position=v} end}
    local Enum={Material={Metal="Metal"}}
    local workspace={GetServerTimeNow=function() return now end}
    local stationPrompts,created={},{}
    local Instance={new=function(kind)
        local obj={kind=kind,attrs={}}
        function obj:SetAttribute(k,val) self.attrs[k]=val end
        obj.Triggered={Connect=function(_,fn) obj.fire=fn end}
        obj.PromptButtonHoldBegan={Connect=function(_,fn) obj.hold=fn end}
        obj.PromptButtonHoldEnded={Connect=function(_,fn) obj.release=fn end}
        table.insert(created,obj)
        return obj
    end}
    local lastKind,lastState,lastPrice
    local canMount=true
    local ObjectiveArt={mount=function(kind,part,anchor)
        lastKind=kind
        assert(anchor.Position.Y==0 and not part.CanCollide)
        return canMount and function(state) lastState=state end or nil
    end}
    local plates=0
    local function plate(_,_,_,price)
        plates+=1
        lastPrice=price
        return function(nextPrice) lastPrice=nextPrice end
    end
    local rackSign, rackPrice
    local Wayfinding={plate=plate,stationPlate=plate,rack=function(_,design,_,_,price)
        rackSign,rackPrice=design,price
    end}
    local hum={Health=30,MaxHealth=100}
    local valid=true
    local function validInteraction() return valid and hum or nil end
    local relayMask=0
''' + shop + r'''
    now=300
    local actor=operator(1)
    actor:SetAttribute("IYSurvivalPoints",150)
    createStation({kind="AID",name="A",prompt="Aid",label="Aid",action="Heal",code="01",
        plate="AID",accent={},color={},position=v(0,1.5,0),canBuy=function() return true end,
        grant=function(_,target) target.Health=math.min(target.MaxHealth,target.Health+45) end})
    assert(lastKind=="AID" and lastState=="ARMED" and lastPrice=="200 PTS")
    assert(created[1].attrs.TZVisualState=="MOUNTED" and created[1].Transparency==1 and not created[1].CanQuery)
    assert(created[1].attrs.TZStationOfferKind=="AID" and created[2].MaxActivationDistance==9)
    local aid=created[2]
    aid.hold(actor)
    now+=.66
    aid.fire(actor)
    assert(actor:GetAttribute("IYSurvivalPoints")==150 and hum.Health==30)
    relayMask=3
    stationPrompts.AID.setPlate(Plan.supplyPrice("AID",relayMask).." PTS")
    aid.fire(actor)
    assert(actor:GetAttribute("IYSurvivalPoints")==150,"a fresh hold is required")
    hum.Health=88
    aid.hold(actor)
    now+=.66
    aid.release(actor); aid.fire(actor); aid.fire(actor)
    assert(lastPrice=="150 PTS" and actor:GetAttribute("IYSurvivalPoints")==0 and hum.Health==100)
    local receipt=StationOffer.read(actor:GetAttribute(StationOffer.ATTRIBUTE),now)
    assert(receipt.tag=="PAID" and receipt.gain==12 and receipt.cost==150 and receipt.balance==0)
    assert(not StationOffer.read(actor:GetAttribute(StationOffer.ATTRIBUTE),now+4))
    actor:SetAttribute("IYSurvivalPoints",240)
    hum.Health=65; aid.hold(actor)
    now+=.66; hum.Health=98; aid.fire(actor)
    receipt=StationOffer.read(actor:GetAttribute(StationOffer.ATTRIBUTE),now)
    assert(receipt.tag=="CHANGED" and receipt.gain==0 and actor:GetAttribute("IYSurvivalPoints")==240 and hum.Health==98)
    hum.Health=60; aid.hold(actor)
    now+=.66; relayMask=0; aid.fire(actor)
    assert(actor:GetAttribute("IYSurvivalPoints")==240 and hum.Health==60)
    relayMask=3
    aid.hold(actor); now+=.2; aid.release(actor); now+=.46; aid.fire(actor)
    assert(hum.Health==60 and actor:GetAttribute("IYSurvivalPoints")==240)
    aid.hold(actor); now+=.66; valid=false; aid.fire(actor); valid=true
    assert(hum.Health==60 and actor:GetAttribute("IYSurvivalPoints")==240)
    local armor=StationOffer.get("ARMOR",3,75,100,24,280)
    assert(armor.cost==250 and armor.gain==36 and armor.tag=="READY")
    assert(StationOffer.get("AID",0,100,100,0,500).tag=="FULL")
    assert(StationOffer.get("ARMOR",0,60,100,24,300).missing==50)
    assert(StationOffer.caption(StationOffer.get("AID",0,87.5,100,0,240),true)=="+12,5 PV")
    local optimistic=StationOffer.get("AID",0,75,100,0,300)
    optimistic.at,optimistic.identity=300,hum
    assert(StationOffer.verify(optimistic,StationOffer.get("AID",3,68,100,0,240),hum,300.66)=="PAID")
    optimistic.release=300.44
    assert(StationOffer.verify(optimistic,StationOffer.get("AID",3,68,100,0,240),hum,300.55)=="RETRY")

    canMount=false
    createStation({kit="VectorSMG",price=360,name="Rack",prompt="Rack",label="Mistral",action="Unlock",code="Rack",
        plate="MISTRAL",accent={},color={},position=v(0,1.5,0)})
    assert(lastKind=="AID" and rackSign==RackSign.get("VectorSMG") and rackPrice=="360 PTS")
    assert(created[3].attrs.TZVisualState=="RACK_ORIGINAL" and created[3].Transparency==1 and plates==1)
    assert(created[4].MaxActivationDistance==9 and created[4].RequiresLineOfSight)
    createStation({kind="ARMOR",name="F",prompt="Armor",label="Armor",action="Armor",code="02",
        plate="ARMOR",accent={},color={},position=v(0,1.5,0),grant=function() end})
    assert(lastKind=="ARMOR" and created[5].attrs.TZVisualState=="NATIVE_FALLBACK" and plates==2)
    assert(created[3].attrs.TZRackOfferId=="VectorSMG" and not created[3].attrs.TZStationOfferKind)
    assert(RackOffer.caption(RackOffer.get("VectorSMG",false,320),true)=="Mistral · Manque 40 pts")
    assert(RackOffer.caption(RackOffer.get("VectorSMG",false,360),false)=="Mistral · Rapid fire")
    assert(not RackOffer.read("Unknown:PAID:300.000",300))
    local attr=Plan.kitAttribute("VectorSMG")
    local rack=created[4]
    local ally=operator(2)
    ally:SetAttribute("IYSurvivalPoints",650)
    rack.hold(ally)
    actor:SetAttribute("IYSurvivalPoints",320); rack.hold(actor)
    actor:SetAttribute("IYSurvivalPoints",650); now+=.66; rack.fire(actor)
    assert(not actor:GetAttribute(attr) and actor:GetAttribute("IYSurvivalPoints")==650)
    assert(RackOffer.read(actor:GetAttribute(RackOffer.ATTRIBUTE),now).tag=="CHANGED")
    rack.hold(actor); now+=.2; rack.release(actor); now+=.46; rack.fire(actor)
    assert(not actor:GetAttribute(attr) and actor:GetAttribute("IYSurvivalPoints")==650)
    rack.hold(actor); now+=.66; valid=false; rack.fire(actor); valid=true
    assert(not actor:GetAttribute(attr) and actor:GetAttribute("IYSurvivalPoints")==650)
    rack.hold(actor); now+=.66; rack.release(actor); rack.fire(actor); rack.fire(actor)
    local unlocked=RackOffer.read(actor:GetAttribute(RackOffer.ATTRIBUTE),now)
    assert(unlocked.tag=="PAID" and unlocked.cost==360 and actor:GetAttribute(attr)==true)
    assert(RackOffer.receipt(unlocked,true)=="Mistral débloqué · 360 pts")
    assert(RackOffer.caption(RackOffer.get("VectorSMG",true,290),true)=="Mistral · Déjà débloqué")
    rack.hold(actor); now+=.66; rack.fire(actor)
    assert(actor:GetAttribute("IYSurvivalPoints")==290)
    assert(ally:GetAttribute("IYSurvivalPoints")==650 and not ally:GetAttribute(attr))
    assert(not RackOffer.read(actor:GetAttribute(RackOffer.ATTRIBUTE),now+4))
    for _,id in ipairs({"Revolver","VectorSMG","Shotgun","Marksman","Sniper"}) do
        assert(RackOffer.get(id,false,1000).cost==Plan.stock(id).price)
    end
end
print("PASS: stations and racks show exact offers, reject invalid holds and never charge twice")
'''
wayfinding = (root / "src/server/SurvivalWayfinding.luau").read_text(encoding="utf-8")
art = wayfinding[wayfinding.index("local Art ="):wayfinding.index("function Art.extraction")]
program += r'''
do
    local Sign=require("../src/shared/SurvivalRackSign")
    local function coordinates(x,y,z) return {X=x,Y=y,Z=z} end
    local function cf(x,y,z)
        return setmetatable(coordinates(x,y,z),{__mul=function(a,b) return cf(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end})
    end
    local args=function(...) return {...} end
    local CFrame={new=cf}
    local Vector3={new=coordinates}
    local Vector2={new=args}
    local Color3={fromRGB=args}
    local UDim2={new=args,fromScale=args,fromOffset=args}
    local Enum={NormalId={Front="front",Back="back"},Material={Metal="metal",Neon="neon"},
        Font={GothamBold="bold",GothamMedium="medium"}}
    local objects={}
    local Instance={new=function(class)
        local o={ClassName=class}
        table.insert(objects,o)
        return o
    end}
''' + art + r'''
    local seen={}
    for index,id in ipairs(Sign.order()) do
        table.clear(objects)
        local style=Sign.get(id)
        local sku=Plan.stock(id)
        assert(style and sku and not seen[style])
        seen[style]=true
        local station={CFrame=cf((index-3)*9,1.5,118)}
        Art.rack(station,style,"CASIER "..index,id,sku.price.." PTS")
        local faces,parts,prices,names={},{},0,0
        for _,o in ipairs(objects) do
            if o.ClassName=="Part" then
                table.insert(parts,o)
                assert(o.Anchored and not o.CanCollide and not o.CanTouch and not o.CanQuery and not o.CastShadow)
                assert(math.abs(o.CFrame.X-station.CFrame.X)+o.Size.X/2<=2.25)
                assert(math.abs(o.CFrame.Z-118)+o.Size.Z/2<=1)
                assert(o.CFrame.Y-o.Size.Y/2>=-.001 and o.CFrame.Y+o.Size.Y/2<=4.5)
            elseif o.ClassName=="SurfaceGui" then
                assert(not faces[o.Face] and not o.AlwaysOnTop and o.MaxDistance==65)
                faces[o.Face]=true
            elseif o.ClassName=="TextLabel" then
                if o.Text==sku.price.." PTS" then prices+=1 end
                if o.Text==id then names+=1 end
            end
        end
        assert(#parts==10 and faces.front and faces.back and prices==2 and names==2)
    end
    assert(#Sign.order()==5 and not Sign.get("Unknown"))
end
print("PASS: five double-sided equipment signs, bounded collision-free geometry and exact prices")
'''
program += r'''
do
    local Guide=require("../src/shared/SurvivalRackGuide")
    local owned={Revolver=true,Shotgun=true}
    local function locked(id) return not owned[id] end
    assert(Guide.next(nil,locked)=="VectorSMG")
    assert(Guide.next("VectorSMG",locked)=="Marksman")
    assert(Guide.next("Marksman",locked)=="Sniper")
    assert(Guide.next("Sniper",locked)==nil)
    local mark=Guide.encode("Marksman",100)
    assert(Guide.read(mark,100)=="Marksman" and Guide.read(mark,131.999)=="Marksman")
    assert(not Guide.read(mark,132) and not Guide.read(mark,95))
    assert(not Guide.read("Other:132.000",100) and not Guide.encode("Other",100))
    assert(not Guide.read("VectorSMG:999999999.000",100))
    assert(Guide.priority("PREPARE","RELAY","MOVE",nil,false))
    assert(Guide.priority("WAVE",nil,nil,nil,false))
    for _,goal in ipairs({"RESCUE","FIELD_AID","FIELD_ARMOR","AID","ARMOR","EXTRACT"}) do
        assert(not Guide.priority("WAVE",goal,nil,nil,false))
    end
    assert(not Guide.priority("EXTRACT",nil,nil,nil,false))
    assert(not Guide.priority("WAVE","RELAY","RELOAD",nil,false))
    assert(not Guide.priority("PREPARE",nil,"CHOOSE_MODULE",nil,false))
    assert(not Guide.priority("WAVE","RELAY",nil,"HANDOFF",false))
    assert(not Guide.priority("WAVE",nil,nil,nil,true))
    local d,arrow=Guide.approach(28,0,true,true)
    assert(d=="contourner" and not arrow)
    d,arrow=Guide.approach(28,10,false,false)
    assert(d=="above" and not arrow)
    d,arrow=Guide.approach(8,0,false,true)
    assert(d=="ici" and not arrow)
    d,arrow=Guide.approach(12,0,false,true)
    assert(d==nil and arrow)
end
print("PASS: optional rack guide skips owned slots, expires, yields to survival priorities and avoids arrows through barriers")
'''
program += r'''
do
    local Mission=require("../src/shared/SurvivalMission")
    local crew={a=true,b=true,c=true}
    assert(Mission.target(nil,crew)==5)
    assert(Mission.target({wave=5,goal=5,extracted=true,crew=crew},{a=true,b=true,d=true})==10)
    assert(Mission.target({wave=5,goal=5,extracted=true,crew=crew},{a=true,d=true})==5)
    assert(Mission.target({wave=8,goal=5,extracted=false,crew=crew},crew)==5)
    assert(Mission.target({wave=5,goal=15,extracted=true,crew=crew},crew)==15)
    assert(Mission.target({wave=15,goal=10,extracted=true,crew=crew},crew)==20)
    local current=Mission.decode(Mission.encode(Mission.snapshot(5,2,nil,false)))
    assert(current.goal==5 and current.cleared==2 and current.state=="ACTIVE")
    assert(Mission.prepare(current,3,true):find("2/5",1,true))
    local ready=Mission.snapshot(5,5,nil,false)
    assert(ready.state=="READY" and not Mission.result(ready,true))
    local early=Mission.snapshot(10,5,5,true)
    assert(early.state=="EARLY" and Mission.result(early,true)=="Extraction réussie avant l’objectif 10")
    local missed=Mission.snapshot(5,6,nil,true)
    assert(missed.state=="INCOMPLETE" and Mission.result(missed,true)=="Vague 5 franchie · Pas d’extraction")
    local done=Mission.snapshot(10,10,10,true)
    assert(Mission.result(done,false)=="Goal met · Extraction 10+")
    assert(not Mission.decode("10,5,ACHIEVED") and not Mission.decode("6,2,ACTIVE"))
end
print("PASS: optional squad goals advance on real extracts, preserve early extracts and reset for a changed crew")
'''
route_src=(root / "src/server/SurvivalRouteArt.luau").read_text(encoding="utf-8")
route_body=route_src[route_src.index("local Art={}"):].replace("return Art", "return Art,clear")
program += r'''
do
    local Plan=require("../src/shared/SurvivalMapRoutes")
    local seen,kinds,guides={}, {}, 0
    local list=Plan.markers()
    for _,m in ipairs(list) do
        assert(Plan.safeShape(m))
        local key=m.x..","..m.z
        assert(not seen[key],"two signs at the same coordinate")
        seen[key]=true
        kinds[m.kind]=(kinds[m.kind] or 0)+1
        if m.guide then guides+=1 end
    end
    assert(#list<=Plan.MAX_MARKS and guides<=Plan.MAX_GUIDES and guides==7)
    assert(kinds.HALL>=28 and kinds.RELAY>=4 and kinds.DOCK>=6 and kinds.EXIT>=7)
    assert(not Plan.safeShape({kind="HALL",x=0,z=61,dx=0,dz=1}))
    assert(Plan.TYPES.RELAY.notches==1 and Plan.TYPES.HALL.notches==2
        and Plan.TYPES.DOCK.notches==3 and Plan.TYPES.EXIT.notches==4)
    local function v(x,y,z)
        return setmetatable({X=x,Y=y,Z=z},{
            __add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
            __mul=function(a,n) return v(a.X*n,a.Y*n,a.Z*n) end,
        })
    end
    local Vector3={new=v}
    local Color3={fromRGB=function(...) return {...} end}
    local floor,blocked,raised={Name="TERMINAL / floor"},false,false
    local calls=0
    local workspace={Raycast=function(_,at,delta)
        calls+=1
        if delta.Y<0 then return {Instance=floor,Normal=v(0,1,0),Position=v(at.X,raised and 3 or 0,at.Z)} end
        return blocked and {} or nil
    end}
    local _,clear=(function()
''' + route_body + r'''
    end)()
    assert(clear(list[1],{},5.5) and calls==7)
    calls=0; blocked=true
    assert(not clear(list[1],{},5.5) and calls==5)
    calls=0; blocked=false; raised=true
    assert(not clear(list[1],{},5.5) and calls==1)
    calls=0; raised=false; floor.Name="container"
    assert(not clear(list[1],{},5.5) and calls==1)
end
print("PASS: bounded lane network avoids the gate opening and skips a blocked segment, raised floor or wrong collider")
'''
muster_src=(root / "src/server/SurvivalMusterArt.luau").read_text(encoding="utf-8")
muster_art=muster_src[muster_src.index("local Art={}"):].replace("return Art", "return Art")
program += r'''
do
    local Plan=require("../src/shared/SurvivalMusterPlan")
    local Gate=require("../src/shared/SurvivalGatePlan")
    local function raw(...) return {...} end
    local function enum() return setmetatable({}, {__index=function(_,k) return k end}) end
    local Enum={NormalId=enum(),Font=enum(),TextXAlignment=enum(),Material=enum()}
    local Color3,Vector2,Vector3,UDim2={fromRGB=raw},{new=raw},{new=raw},{fromOffset=raw}
    local CFrame={lookAt=raw}
    local nodes={}
    local Instance={new=function(class)
        local n={class=class}
        table.insert(nodes,n)
        return n
    end}
    local attrs,listeners,disconnects={},{},0
    local workspace={
        GetAttribute=function(_,k) return attrs[k] end,
        GetAttributeChangedSignal=function(_,k)
            return {Connect=function(_,f)
                listeners[k]=f
                return {Disconnect=function() disconnects+=1 end}
            end}
        end,
    }
    local disposed
    local plate={Destroying={Connect=function(_,f) disposed=f end}}
    local Art=(function()
''' + muster_art + r'''
    end)()
    Art.board(plate,"TERMINAL ZÉRO")
    local status,spawn
    for _,n in ipairs(nodes) do
        if n.Text=="HALL PAR LES CÔTÉS / HALL VIA SIDE LANES" then status=n end
        if n.Text=="VOUS / YOU" then spawn=n end
    end
    assert(status and spawn and #nodes<100)
    attrs.IYSurvivalGatePresent=true
    listeners.IYSurvivalGatePresent()
    assert(status.Text=="RACCOURCI : 2 RELAIS / SHORTCUT: 2 RELAYS")
    attrs.IYSurvivalGateOpen=true
    listeners.IYSurvivalGateOpen()
    assert(status.Text=="RACCOURCI OUVERT / SHORTCUT OPEN")
    local base=#nodes
    Art.defenses(plate,{})
    assert(#nodes==base,"no phantom stations")
    local state,duration,refreshPower="OFF",7,nil
    local refresh
    local assembly={
        GetAttribute=function(_,key) return key=="TZDefenseState" and state or duration end,
        GetAttributeChangedSignal=function(_,key)
            return {Connect=function(_,f)
                if key=="TZDefenseState" then refresh=f else refreshPower=f end
                return {Disconnect=function() disconnects+=1 end}
            end}
        end,
    }
    local mounted={{code="G-01",x=-57,z=96,lure=false,assembly=assembly}}
    Art.defenses(plate,mounted)
    local boardState,correctPin,phantom
    local px,py=Plan.toBoard(-57,96)
    for i=base+1,#nodes do
        local n=nodes[i]
        if n.Text=="HORS VAGUE / OFF" then boardState=n end
        if n.Text=="L-01" or n.Text=="G-02" then phantom=true end
        if n.class=="Frame" and n.Position[1]==px and n.Position[2]==py then correctPin=true end
    end
    assert(correctPin and boardState and not phantom)
    local mountedCount=#nodes
    Art.defenses(plate,mounted)
    assert(#nodes==mountedCount,"duplicated defense markers")
    state="READY"; refresh(); assert(boardState.Text=="PRÊT / READY · 7s")
    duration=9; refreshPower(); assert(boardState.Text=="PRÊT / READY · 9s")
    state="ACTIVE"; refresh(); assert(boardState.Text=="ACTIF / ACTIVE")
    state="SPENT"; refresh(); assert(boardState.Text=="RECHARGE / SPENT")
    state="OFF"; refresh(); assert(boardState.Text=="HORS VAGUE / OFF")
    disposed()
    assert(disconnects==4)
    Art.defenses(plate,mounted)
    assert(#nodes==mountedCount,"destroyed board mounted again")
    local arena={}
    Art.forward(arena)
    for _,n in ipairs(nodes) do
        if n.class=="Part" then
            assert(n.Parent==arena and n.Anchored and not n.CanCollide and not n.CanQuery and not n.CanTouch and not n.CastShadow)
        end
    end
    assert(Plan.MUSTER.z>Plan.KIT.z and Plan.MUSTER.z<Plan.AID.z and Plan.AID.z<Plan.BEACON.z)
    assert(Plan.AID.x>0 and Plan.ARMOR.x<0 and Plan.RELAYS[1].x<0 and Plan.RELAYS[2].x>0)
    for _,route in ipairs(Plan.ROUTES) do
        for i=2,#route do
            local a,b=route[i-1],route[i]
            if (a.z-Gate.Z)*(b.z-Gate.Z)<0 then
                local x=a.x+(b.x-a.x)*(Gate.Z-a.z)/(b.z-a.z)
                assert(math.abs(x)>Gate.WALL_WIDTH/2)
            end
        end
    end
end
print("PASS: muster diagram shares live objective coordinates, truthful gate and live mounted defense markers")
'''
hall_src=(root / "src/server/SurvivalHallArt.luau").read_text(encoding="utf-8")
hall_art=hall_src[hall_src.index("local Art={}"):].rstrip()
program += r'''
do
    local Plan=require("../src/shared/SurvivalHallPlan")
    local function raw(...) return {...} end
    local function v(x,y,z)
        return setmetatable({X=x,Y=y,Z=z},{__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end})
    end
    local function enum() return setmetatable({}, {__index=function(_,k) return k end}) end
    local Enum={NormalId=enum(),Font=enum(),TextXAlignment=enum(),Material=enum()}
    local Color3,Vector2,Vector3,UDim2={fromRGB=raw},{new=raw},{new=v},{fromOffset=raw}
    local CFrame={new=function(a,b,c) return type(a)=="table" and a or v(a,b,c) end,
        lookAt=function(a,b) return {position=a,look=b} end}
    local nodes,counts,connections={}, {},0
    local Instance={new=function(class)
        local n={class=class}
        function n:SetAttribute(k,val) self[k]=val end
        n.Destroying={Connect=function(_,f) n.cleanup=f end}
        table.insert(nodes,n)
        return n
    end}
    local attrs,changed={}
    local workspace={
        GetAttribute=function(_,k) return attrs[k] end,
        GetAttributeChangedSignal=function(_,k)
            assert(k=="IYSurvivalRelayMask")
            return {Connect=function(_,f) connections+=1; changed=f
                return {Disconnect=function() connections-=1 end}
            end}
        end,
    }
    local function wall(x)
        return {Position=v(x,8,11),Size=v(3,16,72),CanCollide=true,
            CFrame={RightVector=v(1,0,0),UpVector=v(0,1,0)},IsA=function() return true end}
    end
    local walls={["WAREHOUSE / west wall"]=wall(-30),["WAREHOUSE / east wall"]=wall(30)}
    local arena={FindFirstChild=function(_,name) return walls[name] end}
    local Art=(function()
''' + hall_art + r'''
    end)()
    assert(not Plan.wallMatches(1,30,8,11,3,16,72,0))
    Art.build(arena)
    assert(nodes[1].TZSorterCircuits==2 and nodes[1].Parent==arena and connections==1)
    local applied,rendered={},0
    for _,n in ipairs(nodes) do
        if n.class=="Part" then
            rendered+=1
            assert(n.Anchored and not n.CanCollide and not n.CanQuery and not n.CanTouch and not n.CastShadow)
        elseif n.class=="TextLabel" and n.Text:find("CIRCUIT") then
            table.insert(applied,n)
        end
    end
    assert(rendered==20 and #applied==6)
    for mask=0,3 do
        attrs.IYSurvivalRelayMask=mask
        changed()
        for i,n in ipairs(applied) do
            local index=i<=3 and 1 or 2
            assert((n.Text:find("ONLINE")~=nil)==Plan.circuit(mask,index))
        end
    end
    nodes[1].cleanup()
    assert(connections==0)
    table.clear(nodes)
    walls["WAREHOUSE / east wall"].Size=v(3,18,72)
    Art.build(arena)
    assert(nodes[1].TZSorterCircuits==1,"do not paint on a wall that does not match the physical bay")
    nodes[1].cleanup()
end
print("PASS: hall geometry is passive; each interior circuit follows only its own relay and releases its listener")
'''
yard_src=(root / "src/server/SurvivalYardPassageArt.luau").read_text(encoding="utf-8")
yard_art=yard_src[yard_src.index("local Art={}"):].rstrip()
program += r'''
do
    local Plan=require("../src/shared/SurvivalYardPassages")
    assert(Plan.candidate(Plan.ZONES[1].options[1]) and Plan.candidate(Plan.ZONES[2].options[1]))
    assert(not Plan.candidate({x=43,z=101}) and not Plan.candidate({x=65,z=149}))
    local checked=0
    local alternate=Plan.select(Plan.ZONES[1],function()
        checked+=1
        return checked==2
    end)
    assert(alternate==Plan.ZONES[1].options[2])
    assert(not Plan.select(Plan.ZONES[2],function() return false end))
    local solids=Plan.blocks()
    assert(#solids==3 and solids[3].y-solids[3].h/2==Plan.CLEAR_HEIGHT)
    local inset=math.abs(solids[1].x)-solids[1].w/2
    assert(math.abs(2*inset-Plan.CLEAR_WIDTH)<.001 and Plan.CLEAR_WIDTH>=8)
    local envelope=Plan.bounds(Plan.ZONES[1].options[1])
    assert(math.abs((envelope.w-Plan.WIDTH)/2-8)<.001 and (envelope.d-Plan.DEPTH)/2==8)
    local function raw(...) return {...} end
    local function v(x,y,z) return {X=x,Y=y,Z=z} end
    local function enum() return setmetatable({}, {__index=function(_,k) return k end}) end
    local Enum={NormalId=enum(),Font=enum(),TextXAlignment=enum(),Material=enum(),RaycastFilterType=enum()}
    local Color3,Vector2,Vector3,UDim2={fromRGB=raw},{new=raw},{new=v},{fromOffset=raw}
    local CFrame={new=v}
    local OverlapParams,RaycastParams={new=function() return {} end},{new=function() return {} end}
    local obstruction,badFloor=false,false
    local probes=0
    local workspace={
        GetPartBoundsInBox=function(_,center,size,params)
            assert(center.Y-size.Y/2>0 and params.RespectCanCollide and params.MaxParts==1)
            return obstruction and {true} or {}
        end,
        Raycast=function()
            probes+=1
            return {Instance={Name=badFloor and "pallet" or "TERMINAL / floor"},Normal=v(0,1,0),Position=v(0,0,0)}
        end,
    }
    local nodes,painted={},0
    local WorldPbr={apply=function(_,kind) assert(kind=="freight_steel"); painted+=1 end}
    local useSkin=false
    local Skin={mount=function() return useSkin end}
    local Instance={new=function(class)
        local n={class=class}
        function n:SetAttribute(k,val) self[k]=val end
        table.insert(nodes,n)
        return n
    end}
    local Art=(function()
''' + yard_art + r'''
    end)()
    Art.build({})
    assert(nodes[1].TZPhysicalCrossings==2 and probes==18 and painted==6)
    local physics,visual=0,0
    for _,n in ipairs(nodes) do
        if n.class=="Part" then
            assert(n.Anchored and not n.CanTouch and n.CanQuery==n.CanCollide)
            if n.CanCollide then physics+=1 else visual+=1 end
        end
    end
    assert(physics==6 and visual==40)
    table.clear(nodes); useSkin=true
    Art.build({})
    local hidden=0
    for _,n in ipairs(nodes) do
        if n.class=="Part" and n.CanCollide then
            assert(n.CanQuery and n.Transparency==1)
            hidden+=1
        end
    end
    assert(hidden==6,"mounting both meshes changes the body render, not physics")
    table.clear(nodes); probes=0; obstruction=true
    Art.build({})
    assert(#nodes==1 and nodes[1].TZPhysicalCrossings==0 and probes==0)
    table.clear(nodes); obstruction=false; badFloor=true
    Art.build({})
    assert(#nodes==1 and nodes[1].TZPhysicalCrossings==0 and probes>0)
end
print("PASS: yard passages reserve both flanks, leave physical openings and mount nothing over occupied or wrong terrain")
'''
program += r'''
do
    local Nav=require("../src/shared/SurvivalYardNavPlan")
    local room={x=65,z=-108}
    local a,b={x=68,y=3,z=-126},{x=61,y=3,z=-91}
    local beams={}
    for _,part in ipairs(require("../src/shared/SurvivalYardPassages").blocks()) do
        if part.label~="roof" then table.insert(beams,part) end
    end
    local function clear(start,finish,r,blockedCenter)
        for i=0,120 do
            local x=start.x+(finish.x-start.x)*i/120-room.x
            local z=start.z+(finish.z-start.z)*i/120-room.z
            for _,beam in ipairs(beams) do
                if math.abs(x-beam.x)<beam.w/2+r and math.abs(z)<beam.d/2+r then return false end
            end
            if blockedCenter and math.abs(x)<4 and math.abs(z)<3 then return false end
        end
        return true
    end
    local through=Nav.find(room,a,b,1.8,clear)
    assert(through and through[1].x==room.x and through[2].x==room.x and through[1].z<through[2].z)
    local reverse=Nav.find(room,b,a,1.8,clear)
    assert(reverse and reverse[1].x==room.x and reverse[1].z>reverse[2].z)
    local blockedA,blockedB={x=65,y=3,z=-129},{x=65,y=3,z=-89}
    local flank=Nav.find(room,blockedA,blockedB,1.8,function(p,q,r) return clear(p,q,r,true) end)
    assert(flank and math.abs(flank[1].x-room.x)>8 and flank[1].x==flank[2].x)
    assert(not Nav.find(room,a,b,1.8,function() return false end))
    assert(not Nav.find(room,a,{x=61,y=13,z=-91},1.8,clear))
    assert(Nav.arrived(1,2.1,.5) and not Nav.arrived(1,8,.5) and not Nav.arrived(3.9,0,0))
end
print("PASS: yard routing picks a real through lane or clear flank and never consumes height-separated waypoints")
'''
nav_src=(root / "src/server/SurvivalYardNav.luau").read_text(encoding="utf-8")
nav_body=nav_src[nav_src.index("local Nav={}"):].rstrip()
program += r'''
do
    local Policy=require("../src/shared/SurvivalYardNavPlan")
    local Passages=require("../src/shared/SurvivalYardPassages")
    local function v(x,y,z) return {X=x,Y=y,Z=z} end
    local Vector3={new=v}
    local Enum={RaycastFilterType={Include="Include"}}
    local RaycastParams={new=function() return {} end}
    local beam={IsA=function() return true end,CanCollide=true}
    local arena,group,model={},{},{}
    group.Parent,model.Parent=arena,group
    function arena:FindFirstChild(name) assert(name=="TERMINAL ZÉRO / yard crossings"); return group end
    function group:GetChildren() return {model} end
    function model:IsA(class) return class=="Folder" end
    function model:GetChildren() return {beam,beam,beam} end
    function model:GetAttribute(k) return k=="TZCrossingX" and 65 or -108 end
    local blocked=false
    local casts=0
    local workspace={FindFirstChild=function() return arena end,
        Raycast=function() casts+=1; return blocked and {} or nil end}
    local Nav=(function()
''' + nav_body + r'''
    end)()
    local a={root={Position=v(68,3,-126)},spec={scale=1.2}}
    local b={root={Position=v(68,3,-126)},spec={scale=1}}
    local player={root={Position=v(61,3,-91)}}
    assert(not Nav.advance(a,player,100,true) and casts==0)
    local p,progress=Nav.advance(a,player,100,false)
    assert(p and p.X==65 and p.Z<-108 and not progress and casts>0)
    local previous=casts
    assert(not Nav.advance(b,player,100,false) and casts==previous,"one local plan per server tick")
    a.root.Position=p
    local next,advanced=Nav.advance(a,player,100.3,true)
    assert(next and next.Z>-108 and advanced,"keep the vetted turn even if the player briefly comes into sight")
    blocked=true
    assert(not Nav.advance(a,player,101,false) and a.yardRoute==nil)
    Nav.clear(a)
    model.Parent=nil
    assert(not Nav.advance(a,player,102,false),"ignore a passage removed during play")
end
print("PASS: live yard mover bounds queries, keeps its turn, rechecks new obstructions and ignores removed passages")
'''
relay_art=(root / "src/server/SurvivalRelayLandmark.luau").read_text(encoding="utf-8")
program += r'''
do
    local Muster=require("../src/shared/SurvivalMusterPlan")
    local function raw(...) return {...} end
    local vector
    local mt={
        __add=function(a,b) return vector(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
        __sub=function(a,b) return vector(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
    }
    vector=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},mt) end
    local function enum() return setmetatable({}, {__index=function(_,k) return k end}) end
    local Enum={NormalId=enum(),Font=enum(),Material=enum()}
    local Color3,Vector2,Vector3,UDim2={fromRGB=raw},{new=raw},{new=vector},{fromOffset=raw}
    local nodes={}
    local Instance={new=function(class)
        local n={class=class,SetAttribute=function(self,k,v) self[k]=v end}
        nodes[#nodes+1]=n
        return n
    end}
    local Art=(function()
''' + relay_art + r'''
    end)()
    local Plan=require("../src/shared/SurvivalPlan")
    local marks,states={},{ }
    for i,point in ipairs(Muster.RELAYS) do
        table.clear(nodes)
        local relay={Position=vector(point.x,2,point.z),Size=vector(2.4,4,1.5)}
        states[i]=Art.mount(relay,i)
        assert(nodes[1].Parent==relay and states[i])
        local signs,parts,ribbons={},0,0
        marks[i]={}
        for _,n in ipairs(nodes) do
            if n.class=="Part" then
                parts+=1
                assert(n.Anchored and not n.CanCollide and not n.CanTouch and not n.CanQuery and not n.CastShadow)
                assert(n.Position.Y-n.Size.Y/2>3.8 and n.Position.Y+n.Size.Y/2<8.5)
                assert(math.abs(n.Position.X-point.x)+n.Size.X/2<1.6)
                assert(math.abs(n.Position.Z-point.z)+n.Size.Z/2<1.6)
            elseif n.class=="SurfaceGui" then
                assert(not signs[n.Face] and not n.AlwaysOnTop and n.MaxDistance==95)
                signs[n.Face]=true
            elseif n.Text=="À RÉTABLIR / OFF" then
                marks[i][#marks[i]+1]=n
            elseif n.class=="Frame" and n.Size[1]==24 then
                ribbons+=1
            end
        end
        assert(signs.Front and signs.Back and signs.Left and signs.Right)
        assert(parts==7 and #marks[i]==4 and ribbons==i*4)
    end
    local function applied(mask)
        for i,state in ipairs(states) do state(mask==i or mask==3) end
        for i,labels in ipairs(marks) do
            for _,label in ipairs(labels) do
                local powered=mask==i or mask==3
                assert(label.Text==(powered and "ACTIF / ONLINE" or "À RÉTABLIR / OFF"))
            end
        end
    end
    for _,first in ipairs({1,2}) do
        applied(0)
        local mask=Plan.activateRelay(0,first)
        applied(mask)
        applied(Plan.activateRelay(mask,3-first))
        applied(0)
    end
end
print("PASS: relay landmarks are four-sided, passive, bounded and reflect both activation orders and resets")
'''
defense_src=(root / "src/server/SurvivalDefense.luau").read_text(encoding="utf-8")
defense_body=defense_src[defense_src.index("local Defense={}"):].rstrip()
program += r'''
do
    local Plan=require("../src/shared/SurvivalDefensePlan")
    local vector
    local mt={__add=function(a,b) return vector(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
        __sub=function(a,b) return vector(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
        __mul=function(a,n) return vector(a.X*n,a.Y*n,a.Z*n) end}
    vector=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},mt) end
    local cf
    local cfmeta={__mul=function(a,b) return cf(a.Position+b.Position) end}
    cf=function(a,b,c) return setmetatable({Position=type(a)=="table" and a or vector(a,b,c)},cfmeta) end
    local enum=setmetatable({},{__index=function(_,k) return k end})
    local Enum={Material=enum,RaycastFilterType=enum}
    local Color3,Vector3,CFrame={fromRGB=function(...) return {...} end},{new=vector},{new=cf,lookAt=cf}
    local parts,prompts,labels,timers={},{},{},{}
    local now=10
    local function new(class)
        local p={SetAttribute=function(self,k,v) self[k]=v end}
        if class=="Part" then parts[#parts+1]=p end
        if class=="ProximityPrompt" then
            p.Triggered={Connect=function(_,f) p.fire=f end}
            prompts[#prompts+1]=p
        end
        return p
    end
    local Instance={new=new}
    local RaycastParams,OverlapParams={new=function() return {} end},{new=function() return {} end}
    local obstruction,blockPositiveZ
    local workspace={Raycast=function(_,from,direction)
            if direction.Y==-2 then
                local floor=from.Z==79 and math.abs(from.X+57)<2 and "RAMP" or "TERMINAL / floor"
                return {Position=vector(0,0,0),Instance={Name=floor}}
            end
            return ((obstruction and from.Y<=obstruction) or (blockPositiveZ and direction.Z>0))
                and {Instance={Name="barrier"}} or nil
        end,
        GetPartBoundsInBox=function(_,c)
            local p=c.Position
            return (p.X==-59 or p.X==-57 and math.abs(p.Z-104.9)<.001) and {true} or {}
        end,
        GetServerTimeNow=function() return now end}
    local Signs={plate=function()
        local index=#labels+1; labels[index]=""
        return function(copy) labels[index]=copy end
    end}
    local task={delay=function(_,f) timers[#timers+1]=f end}
    local Defense=(function()
''' + defense_body + r'''
    end)()
    local function fighter(armor,x,y,z)
        local p={IYSurvivalArmor=armor,GetAttribute=function(self,k) return self[k] end,
            SetAttribute=function(self,k,v) self[k]=v end}
        return {player=p,root={Position=vector(x,y,z)}}
    end
    local holder=fighter(60,56,3,101)
    local ally=fighter(60,58,3,100)
    local distant=fighter(0,66,3,101)
    local upstairs=fighter(0,56,9,101)
    local player=holder.player
    local far=fighter(0,164,3,155)
    local team=function() return {holder,ally,distant,upstairs,far} end
    local totals={}
    local function note(p,key,n)
        assert(p==player)
        totals[key]=(totals[key] or 0)+n
    end
    local mounted=Defense.build({},function(p) return p==player end,team,60,note)
    assert(#mounted==4 and mounted[1].code=="G-01" and mounted[1].x==-57 and mounted[1].z==96)
    assert(mounted[3].lure and mounted[3].code=="L-01")
    assert(mounted[1].assembly.TZDefenseState=="OFF")
    assert(#prompts==4 and #parts==130)
    assert(mounted[4].support and mounted[4].code=="S-01")
    assert(prompts[3].Name=="LureDefense" and not prompts[3].Enabled)
    assert(prompts[1].Parent.CFrame.Position.X==-57 and not prompts[1].Enabled)
    local counts,firstLens={},{ }
    for _,p in ipairs(parts) do
        assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow)
        counts[p.Name]=(counts[p.Name] or 0)+1
        if p.Name=="Defense approach chevron" then
            local code=p.Parent.Name:sub(1,4)
            assert(p.Material==Enum.Material.SmoothPlastic)
            if code=="G-01" then
                assert(math.abs(p.CFrame.Position.X+57)>12 and math.abs(p.CFrame.Position.Z-96)<1,
                    "do not mark a blocked or raised approach")
            end
        elseif p.Name~="Defense perimeter" then
            local code=p.Parent.Name:sub(1,4)
            local station
            for _,m in ipairs(mounted) do if m.code==code then station=m end end
            assert(station)
            local pos=p.CFrame.Position
            assert(math.abs(pos.X-station.x)+p.Size.X/2<=2.75 and math.abs(pos.Z-station.z)+p.Size.Z/2<=1)
            assert(pos.Y-p.Size.Y/2>=0 and pos.Y+p.Size.Y/2<5)
            if p.Name=="Defense status lens" and code=="G-01" then firstLens[#firstLens+1]=p end
        end
    end
    assert(counts["Defense approach chevron"]==32 and mounted[1].assembly.TZDefenseApproaches==2)
    assert(counts["Cryo upright"]==4 and counts["Lure resonator"]==2 and counts["Armor cartridge"]==3)
    assert(#firstLens==6 and firstLens[1].Material==Enum.Material.Metal)
    Defense.phase(true,40)
    prompts[1].fire({})
    assert(prompts[1].Enabled and #timers==0)
    prompts[1].fire(player); prompts[1].fire(player)
    assert(not prompts[1].Enabled and prompts[2].Enabled and #timers==1)
    assert(mounted[1].assembly.TZDefenseState=="ACTIVE" and mounted[2].assembly.TZDefenseState=="READY")
    for _,lens in ipairs(firstLens) do assert(lens.Material==Enum.Material.Neon) end
    assert(Plan.readNotice(player.TZDefenseReceipt,10,true)=="GIVRE ACTIF · 7 s")
    assert(Plan.readNotice(player.TZDefenseReceipt,16,false)=="FROST ACTIVE · 1 s")
    assert(not Plan.readNotice(player.TZDefenseReceipt,17,false))
    local enemy={speed=10}
    local ice=vector(-57,3,96)
    local speed,frostExpiry=Defense.speed(enemy,ice,16.9,7.2)
    assert(speed==6.2 and frostExpiry==17)
    assert(select(2,Defense.speed(enemy,ice,17,7.2))==nil)
    assert(Plan.signal(true,10,42,42,nil,true,false)=="FROST")
    assert(Plan.signal(true,10,41,42,nil,true,true)=="LURE")
    assert(not Plan.signal(true,10,43,42,nil,true,true))
    assert(not Plan.signal(true,10,3,42,11,true,true))
    assert(not Plan.signal(false,10,3,42,nil,true,true))
    assert(Defense.speed(enemy,ice,16.9,5)==5 and Defense.speed(enemy,ice,17,7.2)==7.2)
    assert(Defense.speed(enemy,vector(-57,12,96),11,10)==10)
    assert(Defense.speed(enemy,vector(-46,3,96),11,10)==10)
    assert(Defense.speed({speed=10,fracture=true},ice,11,10)==10)
    assert(Defense.speed({speed=10,shockwave=true},ice,11,10)==10)
    timers[1]()
    for _,lens in ipairs(firstLens) do assert(lens.Material==Enum.Material.Metal) end
    assert(labels[1]:find("RECHARGE") and not prompts[1].Enabled)
    Defense.phase(false)
    assert(Defense.speed(enemy,ice,11,10)==10)
    now=20
    Defense.phase(true,21)
    prompts[1].fire(player); timers[1]()
    assert(labels[1]:find("GIVRE ACTIF") and Defense.speed(enemy,ice,21,10)==10)
    now=21
    prompts[2].fire(player)
    assert(#timers==2,"no charge used at deadline")
    now=30
    Defense.phase(true,60)
    local lure=prompts[3]
    assert(Plan.readNotice(nil,now,true)==nil)
    assert(Plan.readNotice("BROKEN",now,true)==nil)
    local approach=vector(-23,3,-92)
    local near=vector(-23,3,-83)
    assert(not Defense.distraction(enemy,approach,30))
    lure.fire({})
    assert(lure.Enabled)
    lure.fire(player); lure.fire(player)
    assert(#timers==3 and not lure.Enabled and labels[3]:find("LEURRE ACTIF"))
    assert(Plan.readNotice(player.TZDefenseReceipt,now,false)=="LURE ACTIVE · 5 s")
    local dest,lureExpiry=Defense.distraction(enemy,approach,30)
    assert(dest and dest.Z==-81 and dest.Y==3 and lureExpiry==35)
    assert(Defense.distraction(enemy,near,30)==near)
    assert(Defense.speed(enemy,near,30,10)==10, "lure must not apply frost")
    assert(not Defense.distraction(enemy,approach,30,31), "never cancel a windup")
    assert(not Defense.distraction({shockwave=true},approach,30))
    assert(not Defense.distraction({fracture=true},approach,30))
    assert(not Defense.distraction(enemy,vector(-23,3,-98),30))
    assert(not Defense.distraction(enemy,vector(-23,10,-92),30))
    obstruction=1
    assert(not Defense.distraction(enemy,approach,30), "low cover blocks lure")
    obstruction=4
    assert(not Defense.distraction(enemy,approach,30), "wall blocks lure")
    obstruction=nil
    assert(not Defense.distraction(enemy,approach,35), "lure expires at 5s")
    timers[3]()
    assert(labels[3]:find("RECHARGE"))
    Defense.phase(false)
    assert(not Defense.distraction(enemy,approach,31))
    now=70
    Defense.phase(true,72)
    lure.fire(player); timers[3]()
    assert(labels[3]:find("LEURRE ACTIF") and not Defense.distraction(enemy,approach,72))
    now=80
    Defense.phase(true,100)
    local armor=prompts[4]
    armor.fire(player)
    assert(armor.Enabled and #timers==4 and totals.defenses==4 and not totals.beaconArmor, "empty activation not credited")
    assert(Plan.readNotice(player.TZDefenseReceipt,now,true)=="AUCUN GAIN · CHARGE CONSERVÉE")
    assert(ally.player.TZDefenseReceipt==nil)
    holder.player.IYSurvivalArmor=52
    ally.player.IYSurvivalArmor=21
    obstruction=2
    armor.fire(player)
    assert(armor.Enabled and holder.player.IYSurvivalArmor==52, "walls block armor")
    obstruction=nil
    armor.fire({})
    assert(armor.Enabled and ally.player.IYSurvivalArmor==21)
    armor.fire(player); armor.fire(player)
    assert(not armor.Enabled and #timers==5 and totals.defenses==5 and totals.beaconArmor==26)
    assert(holder.player.IYSurvivalArmor==60 and ally.player.IYSurvivalArmor==39)
    assert(distant.player.IYSurvivalArmor==0 and upstairs.player.IYSurvivalArmor==0)
    assert(Plan.readNotice(player.TZDefenseReceipt,now,true)=="BALISE · +8 ARMURE")
    assert(Plan.readNotice(ally.player.TZDefenseReceipt,now,false)=="BEACON · +18 ARMOR")
    assert(distant.player.TZDefenseReceipt==nil and upstairs.player.TZDefenseReceipt==nil)
    assert(not Plan.readNotice(ally.player.TZDefenseReceipt,83,false))
    assert(Defense.speed(enemy,holder.root.Position,81,10)==10)
    assert(not Defense.distraction(enemy,holder.root.Position,81))
    timers[5]()
    assert(mounted[4].assembly.TZDefenseState=="SPENT")
    Defense.phase(false)
    assert(mounted[4].assembly.TZDefenseState=="OFF")
    Defense.phase(true,110)
    assert(armor.Enabled)

    now=120
    Defense.phase(true,145)
    ally.root.Position=vector(-57,3,85)
    distant.root.Position=vector(-57,3,104)
    upstairs.root.Position=vector(-57,10,96)
    local personal=ally.player.TZDefenseReceipt
    blockPositiveZ=true
    prompts[1].fire(player)
    assert(Plan.readNotice(ally.player.TZDefenseSquadCue,now,true)=="G-01 · GIVRE ACTIF · 7 s")
    assert(ally.player.TZDefenseReceipt==personal and player.TZDefenseSquadCue==nil)
    assert(distant.player.TZDefenseSquadCue==nil and upstairs.player.TZDefenseSquadCue==nil
        and far.player.TZDefenseSquadCue==nil)
    assert(not Plan.readNotice(ally.player.TZDefenseSquadCue,127,true))
    blockPositiveZ=nil
    assert(not Plan.squadNotice("S-01",127))
    assert(not Plan.readNotice(Plan.notice("FROST",127,3),120,false))
    Defense.setPowered(true)
    assert(mounted[1].assembly.TZDefenseDuration==9 and mounted[3].assembly.TZDefenseDuration==7)
    assert(select(2,Defense.speed(enemy,ice,126,10))==127)
    local east=vector(mounted[2].x,3,mounted[2].z)
    ally.root.Position=east
    prompts[2].fire(player)
    assert(select(2,Defense.speed(enemy,east,128,10))==129)
    assert(Plan.readNotice(ally.player.TZDefenseSquadCue,120,false)=="G-02 · FROST ACTIVE · 9 s")
    Defense.setPowered(false)
    assert(mounted[2].assembly.TZDefenseDuration==7)
    assert(select(2,Defense.speed(enemy,east,128,10))==129)

end
print("PASS: cryo defenses skip occupied terrain, validate player, enforce one use, bound slow and expire at wave end; lure is blocked by cover and preserves bosses and windups; armor only grants to nearby eligible allies once")
'''
with tempfile.TemporaryDirectory(dir=root) as tmp:
    script = Path(tmp) / "rescue.luau"
    script.write_text(program, encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(script)], check=True)
