-- Local detail only. The replicated smoke core still occludes on every preset.
local RS=game:GetService("ReplicatedStorage")
local player=game:GetService("Players").LocalPlayer
local touch=game:GetService("UserInputService").TouchEnabled
local Audio=require(script.Parent:WaitForChild("TacticalAudio"))
local Cues=require(RS.Shared.TacticalCues)
-- A cluster of frag bursts must not erase a long-lived smoke plume.
local pools={Smoke={cursor=0},Frag={cursor=0}}
local function emitter(parent,smoke)
    local fx=Instance.new("ParticleEmitter")
    fx.Rate=0
    fx.Texture=smoke and "rbxasset://textures/particles/smoke_main.dds" or "rbxasset://textures/particles/sparkles_main.dds"
    fx.Color=smoke and ColorSequence.new(Color3.fromRGB(142,153,161),Color3.fromRGB(77,88,100))
        or ColorSequence.new(Color3.fromRGB(255,235,154),Color3.fromRGB(241,99,31))
    fx.SpreadAngle=Vector2.new(180,180)
    fx.LightEmission=smoke and 0 or 0.85
    fx.Drag=smoke and 2 or 3
    fx.Acceleration=Vector3.new(0,smoke and 2 or -58,0)
    fx.Rotation=NumberRange.new(-180,180)
    fx.RotSpeed=NumberRange.new(-65,65)
    fx.Transparency=NumberSequence.new(smoke and 0.52 or 0.04,1)
    fx.Parent=parent
    return fx
end
local function create(smoke)
    local a=Instance.new("Attachment")
    a.Name="YardBurst"
    a.Parent=workspace.Terrain
    local slot={anchor=a,dust=emitter(a,true),serial=0}
    if smoke then return slot end
    local light=Instance.new("PointLight")
    light.Color=Color3.fromRGB(255,168,79)
    light.Range=16
    light.Brightness=2.2
    light.Enabled=false
    light.Parent=a
    local sparks=emitter(a,false)
    sparks.Speed=NumberRange.new(26,68)
    sparks.Lifetime=NumberRange.new(0.18,0.42)
    sparks.Size=NumberSequence.new(0.48,0)
    sparks.Orientation=Enum.ParticleOrientation.VelocityParallel
    sparks.Rotation=NumberRange.new(0)
    sparks.RotSpeed=NumberRange.new(0)
    sparks.Squash=NumberSequence.new(-0.45,0)
    slot.light,slot.sparks=light,sparks
    return slot
end
local function embers(slot)
    if slot.embers then return slot.embers end
    local fx=emitter(slot.anchor,false)
    fx.SpreadAngle=Vector2.new(65,65)
    fx.Speed=NumberRange.new(9,24)
    fx.Acceleration=Vector3.new(0,-32,0)
    fx.Drag=1.5
    fx.Lifetime=NumberRange.new(0.38,0.78)
    fx.Size=NumberSequence.new(0.18,0)
    slot.embers=fx
    return fx
end
local function reset(slot)
    slot.serial+=1
    slot.dust:Clear()
    if slot.light then slot.light.Enabled=false end
    if slot.sparks then slot.sparks:Clear() end
    if slot.embers then slot.embers:Clear() end
end
RS:WaitForChild("IronYardDetonation").OnClientEvent:Connect(function(pos,kind,epoch)
    local camera=workspace.CurrentCamera
    if not camera or epoch~=workspace:GetAttribute("IronYardFireEpoch")
        or workspace:GetAttribute("NeonMatchPhase")~="LIVE" then return end
    local distance=(camera.CFrame.Position-pos).Magnitude
    Audio.play(kind,pos,distance)
    local sparks,dust,glow,flash=Cues.burst(kind,distance,player:GetAttribute("IronYardGraphicsPreset"),touch)
    if not dust then return end
    local smoke=kind=="Smoke"
    local pool=pools[kind]
    pool.cursor=pool.cursor%4+1
    local slot=pool[pool.cursor] or create(smoke)
    pool[pool.cursor]=slot
    reset(slot)
    local serial=slot.serial
    slot.anchor.WorldPosition=pos+Vector3.yAxis*(smoke and 3 or 0.35)
    if flash then
        slot.light.Enabled=true
        task.delay(0.085,function()
            if slot.serial==serial then slot.light.Enabled=false end
        end)
    end
    if sparks>0 then slot.sparks:Emit(sparks) end
    if glow>0 then embers(slot):Emit(glow) end
    slot.dust.Lifetime=smoke and NumberRange.new(3.6,4.9) or NumberRange.new(0.42,0.85)
    slot.dust.Speed=smoke and NumberRange.new(8,15) or NumberRange.new(7,18)
    slot.dust.Size=smoke and NumberSequence.new(5,11) or NumberSequence.new(1.6,5)
    slot.dust:Emit(dust)
end)
local function clearBursts()
    Audio.clear(false)
    for _,pool in pairs(pools) do
        for _,slot in ipairs(pool) do reset(slot) end
    end
end
workspace:GetAttributeChangedSignal("IronYardFireEpoch"):Connect(clearBursts)
workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(clearBursts)
script.Destroying:Connect(function()
    Audio.clear(true)
    for _,pool in pairs(pools) do
        for _,slot in ipairs(pool) do
            slot.serial+=1
            slot.anchor:Destroy()
        end
    end
end)
