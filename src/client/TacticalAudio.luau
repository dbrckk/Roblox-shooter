local CombatMix = require(script.Parent:WaitForChild("CombatMix"))
-- Separate small spatial voice pools keep ricochets from cutting off detonations.
local Cues=require(game:GetService("ReplicatedStorage").Shared.TacticalCues)
local Audio={}
local channels={impact={cursor=0,limit=2},burst={cursor=0,limit=4}}

local function create()
    local anchor=Instance.new("Attachment")
    anchor.Name="YardUtilityAudio"
    anchor.Parent=workspace.Terrain
    return {anchor=anchor}
end

function Audio.play(kind,position,distance)
    local cue=Cues.sound(kind,distance)
    if not cue then return end
    local channel=kind=="Bounce" and channels.impact or channels.burst
    channel.cursor=channel.cursor%channel.limit+1
    local slot=channel[channel.cursor] or create()
    channel[channel.cursor]=slot
    for _,voice in ipairs(slot) do voice:Stop() end
    slot.anchor.WorldPosition=position
    for i,layer in ipairs(cue) do
        local voice=slot[i]
        if not voice then
            voice=Instance.new("Sound")
            voice.SoundGroup = CombatMix.Effects
            voice.Name="TacticalCue"
            voice.RollOffMode=Enum.RollOffMode.InverseTapered
            voice.Parent=slot.anchor
            slot[i]=voice
        end
        voice.SoundId="rbxasset://sounds/"..layer[1]
        voice.Volume=layer[2]
        voice.PlaybackSpeed=layer[3]
        voice.RollOffMinDistance=cue.near
        voice.RollOffMaxDistance=cue.range
        voice:Play()
    end
end

function Audio.clear(destroy)
    for _,channel in pairs(channels) do
        for i,slot in ipairs(channel) do
            for _,voice in ipairs(slot) do voice:Stop() end
            if destroy then
                slot.anchor:Destroy()
                channel[i]=nil
            end
        end
        channel.cursor=0
    end
end
return Audio
