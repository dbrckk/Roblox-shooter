-- Client-only groups let a volume change affect already playing pooled sounds.
local player = game:GetService("Players").LocalPlayer
local service = game:GetService("SoundService")
local Kit = require(game:GetService("ReplicatedStorage").Shared.OperatorKit)
local groups = {}
for _, key in ipairs({"Guns", "Effects"}) do
    local mix = Instance.new("SoundGroup")
    mix.Name = "IronYard"..key
    local function refresh()
        mix.Volume = Kit.read(player,key) / 100
    end
    refresh()
    player:GetAttributeChangedSignal("Kit"..key):Connect(refresh)
    mix.Parent = service
    groups[key] = mix
end
return groups
