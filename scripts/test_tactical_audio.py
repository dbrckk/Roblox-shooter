"""Simulate delayed frames, audible distances, bounded audio pools and teardown."""
from pathlib import Path
import tempfile,subprocess,sys
root=Path(__file__).resolve().parents[1]
audio=(root/'src/client/TacticalAudio.luau').read_text()
program=r"""
local Cues=require("../src/shared/TacticalCues")
for _,hz in ipairs({20,30,45,60,120}) do
    local elapsed=0
    for step=1,Cues.STEPS do
        local waitTime=Cues.waitForStep(step,elapsed)
        if waitTime>0 then elapsed+=math.ceil(waitTime*hz)/hz end
        if step==10 then elapsed+=0.12 end
    end
    assert(elapsed>=1.2-1e-8 and elapsed<1.2+1/hz+1e-8)
end
local hits,previous=0,-4
for step=1,36 do
    if Cues.bounce(25,step,previous,hits) then
        hits+=1
        previous=step
    end
end
assert(hits==3 and not Cues.bounce(12,9,1,1) and not Cues.bounce(65,35,3,1))
assert(not Cues.sound("Bounce",58) and Cues.sound("Bounce",57))
assert(not Cues.sound("Smoke",84) and Cues.sound("Frag",84))
assert(not Cues.sound("Frag",165) and not Cues.sound("Other",0))
local Enum={RollOffMode={InverseTapered=true}}
local workspace={Terrain={}}
local CombatMix={Effects={}}
local anchors,voices={},{}
local Instance={}
function Instance.new(class)
    local obj={}
    if class=="Attachment" then
        table.insert(anchors,obj)
        function obj:Destroy() self.dead=true end
    else
        assert(class=="Sound")
        table.insert(voices,obj)
        function obj:Play()
            assert(self.SoundGroup==CombatMix.Effects)
            assert(self.Parent.Parent==workspace.Terrain and self.Parent.WorldPosition~=nil)
            assert(self.RollOffMaxDistance>self.RollOffMinDistance)
            self.playing=true
        end
        function obj:Stop() self.playing=false end
    end
    return obj
end
local Audio=(function()
"""+audio[audio.index('local Audio={}'):]+r"""
end)()
Audio.play("Bounce",1,100)
assert(#anchors==0)
Audio.play("Frag",2,3)
local frag=voices[1].SoundId
for i=1,200 do Audio.play("Bounce",i,4) end
assert(voices[1].playing and voices[1].Parent.WorldPosition==2)
for i=1,200 do Audio.play("Smoke",i,5) end
assert(voices[1].SoundId~=frag and #anchors==6 and #voices==10)
Audio.clear(false)
for _,voice in ipairs(voices) do assert(not voice.playing) end
Audio.play("Frag",7,8)
assert(#anchors==6 and voices[1].playing and voices[1].SoundId==frag)
Audio.clear(true)
for _,anchor in ipairs(anchors) do assert(anchor.dead) end
print("Tactical audio: 5 scheduler rates, 400 pooled cues and round cleanup passed")
"""
fx=(root/'src/client/Detonation.client.luau').read_text()
program+=r"""
local preset="QUALITY"
local player={GetAttribute=function() return preset end}
local touch=false
local Audio={play=function() end,clear=function() end}
local signals={}
local function signal(key)
    return {Connect=function(_,fn) signals[key]=fn end}
end
local RS={WaitForChild=function() return {OnClientEvent=signal("burst")} end}
local script={Destroying=signal("destroy")}
local workspace={Terrain={},CurrentCamera={CFrame={Position=vector.zero}}}
function workspace:GetAttribute(k) return k=="IronYardFireEpoch" and 7 or "LIVE" end
function workspace:GetAttributeChangedSignal(k) return signal(k) end
local pending={}
local task={delay=function(_,fn) table.insert(pending,fn) end}
local Enum={ParticleOrientation={VelocityParallel=true}}
local NumberRange={new=function(a,b) return {a,b} end}
local NumberSequence,ColorSequence,Vector2=NumberRange,NumberRange,NumberRange
local Vector3={new=vector.create,yAxis=vector.create(0,1,0)}
local Color3={fromRGB=vector.create}
local Instance={new=function()
    return {Clear=function(self) self.count=0 end,Emit=function(self,n) self.count=n end,
        Destroy=function(self) self.dead=true end}
end}
""" + fx[fx.index("local pools="):].replace("(camera.CFrame.Position-pos).Magnitude","vector.magnitude(camera.CFrame.Position-pos)") + r"""
local fire=signals.burst
fire(vector.zero,"Frag",6)
fire(vector.create(181,0,0),"Frag",7)
fire(vector.zero,"Bounce",7)
assert(#pools.Frag==0)
fire(vector.zero,"Smoke",7)
local cloud=pools.Smoke[1]
assert(cloud.dust.count==16 and cloud.light==nil)
for i=1,5 do fire(vector.zero,"Frag",7) end
local first=pools.Frag[1]
assert(#pools.Frag==4 and cloud.dust.count==16 and first.embers.count==9)
pending[1]()
assert(first.light.Enabled)
pending[5]()
assert(not first.light.Enabled)
preset="ECO"
for i=1,100 do fire(vector.zero,"Frag",7) end
assert(first.sparks.count==6 and first.embers.count==0 and not first.light.Enabled)
fire(vector.zero,"Smoke",7)
assert(pools.Smoke[2].dust.count==5)
preset="QUALITY"
touch=true
fire(vector.zero,"Frag",7)
assert(pools.Frag[2].sparks.count==13 and #pending==5)
signals.IronYardFireEpoch()
assert(first.sparks.count==0 and cloud.dust.count==0)
signals.destroy()
assert(first.anchor.dead and cloud.anchor.dead)
print("Tactical VFX: independent pools, profiles, stale flashes and cleanup passed")
"""
with tempfile.TemporaryDirectory(dir=root) as tmp:
    path=Path(tmp)/'audio.luau'
    path.write_text(program)
    subprocess.run([str(Path(sys.argv[1]).resolve()),str(path)],check=True)
