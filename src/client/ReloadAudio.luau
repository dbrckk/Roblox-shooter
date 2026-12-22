local CombatMix = require(script.Parent:WaitForChild("CombatMix"))
local SoundService = game:GetService("SoundService")
local Audio = {}
local sounds = {
    Release = {"plasticice.mp3", 0.13, 1.18},
    Insert = {"metal.mp3", 0.16, 1.34},
    Shell = {"snap.wav", 0.12, 1.52},
    Bolt = {"metal.mp3", 0.17, 0.88},
    Lock = {"snap.wav", 0.14, 0.84},
}
local voices = {}
local cursor = 0

function Audio.play(cue)
    local settings = sounds[cue]
    if not settings then return end
    cursor = cursor % 2 + 1
    local voice = voices[cursor]
    if not voice then
        voice = Instance.new("Sound")
        voice.SoundGroup = CombatMix.Guns
        voice.Name = "YardReload"
        voice.Parent = SoundService
        voices[cursor] = voice
    end
    voice:Stop()
    voice.SoundId = "rbxasset://sounds/" .. settings[1]
    voice.Volume = settings[2]
    voice.PlaybackSpeed = settings[3]
    voice:Play()
end

function Audio.stop()
    for _, voice in ipairs(voices) do voice:Stop() end
end

script.Destroying:Connect(function()
    for _, voice in ipairs(voices) do voice:Destroy() end
end)
return Audio
