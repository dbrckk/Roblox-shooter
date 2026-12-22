-- Shared simulation timing and spatial cues. Asset references are bundled Roblox sounds.
local Cues = { STEPS=36, HZ=30 }
local sounds = {
    Bounce = {
        range=58, near=5,
        {"metalstone.mp3",0.31,1.43},
    },
    Smoke = {
        range=84, near=8,
        {"plasticice.mp3",0.34,0.64},
        {"snap.wav",0.16,1.35},
    },
    Frag = {
        range=165, near=13,
        {"bass.wav",0.67,0.67},
        {"snap.wav",0.55,0.56},
    },
}
function Cues.sound(kind,distance)
    local cue=sounds[kind]
    if cue and distance>=0 and distance<cue.range then return cue end
end
function Cues.bounce(approachSpeed,step,previous,count)
    -- Resting contacts and consecutive wall scrapes should stay quiet.
    return approachSpeed>=14 and count<3 and step-previous>=4 and step<=Cues.STEPS-3
end
function Cues.waitForStep(step,elapsed)
    return math.max(0,step/Cues.HZ-elapsed)
end
-- Cosmetic counts only. Keep the smoke veil and replicated volume independent.
function Cues.burst(kind,distance,preset,touch)
    if distance>180 or distance<0 then return end
    local low=preset=="ECO" or distance>95
    if kind=="Smoke" then return 0,low and 5 or touch and 9 or 16,0,false end
    if kind~="Frag" then return end
    if low then return 6,3,0,false end
    if touch then return 13,5,0,false end
    if preset=="QUALITY" and distance<=55 then return 24,7,9,true end
    return 18,6,0,true
end
return Cues
