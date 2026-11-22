-- Distance, overlap and local-shooter priority are pure and deterministic.
local Audio = require("../src/shared/WeaponAudioPolicy")
local WeaponConfig = require("../src/shared/WeaponConfig")

for _, weaponId in ipairs(WeaponConfig.Order) do
    local config = WeaponConfig.get(weaponId)
    local layer = Audio.readyLayer(weaponId)
    assert(layer and layer.volume < config.soundLayers[1].volume / 2,
        "Mechanical cue stays under the weapon report")
    local dueAt = 10 + config.fireCooldown * 1.015
    if config.automatic then
        assert(not Audio.readyDue(weaponId, dueAt, dueAt, 12, false),
            "Automatic volleys do not produce a ready cue per bullet")
    else
        local loaded = config.magazineSize and 1 or nil
        assert(not Audio.readyDue(weaponId, dueAt, dueAt - 0.001, loaded, false))
        assert(Audio.readyDue(weaponId, dueAt, dueAt, loaded, false))
        assert(not Audio.readyDue(weaponId, dueAt, dueAt + 0.25, loaded, false),
            "A stalled or resumed client must drop late cues")
        assert(not Audio.readyDue(weaponId, dueAt, dueAt, loaded, true))
        if config.magazineSize then
            assert(not Audio.readyDue(weaponId, dueAt, dueAt, 0, false))
            assert(not Audio.readyDue(weaponId, dueAt, dueAt, nil, false))
        end
    end
end
assert(Audio.readyLayer("Shotgun").playbackSpeed ~= Audio.readyLayer("Sniper").playbackSpeed)
assert(not Audio.readyDue("Unknown", 10, 10, 1, false))
local function allowed(preset, mobile, distance, count)
    return Audio.select(preset, mobile, distance, false, count)
end

local eco = allowed("ECO", true, 30, 0)
assert(eco and eco.layers == 2 and eco.maxVoices == 8)
assert(allowed("ECO", true, 96, 0) == nil, "Mobile ECO range culling")
assert(allowed("ECO", true, 95, 0) ~= nil, "Distance inclusive at boundary")
assert(allowed("ECO", true, 35, 8) == nil, "Mobile ECO voice cap")
local farMix = allowed("BALANCED", true, 100, 0)
assert(farMix.layers == 1 and farMix.highGain == -10
    and farMix.midGain == -3 and farMix.lowGain == 0,
    "Far audio reduces layers AND loses high frequencies")
local nearMix = allowed("BALANCED", true, 60, 0)
assert(nearMix.layers == 2 and nearMix.highGain == 0
    and nearMix.midGain == 0, "Near audio stays clear and layered")
assert(allowed("BALANCED", true, 131, 0) == nil)
assert(allowed("BALANCED", false, 170, 0).layers == 1)
assert(allowed("QUALITY", false, 204, 0) ~= nil)
assert(allowed("QUALITY", false, 206, 0) == nil)
assert(allowed("QUALITY", false, 30, 24) == nil)
assert(allowed("QUALITY", true, 30, 16) == nil)
assert(allowed("QUALITY", true, 30, 15) ~= nil)
assert(allowed(nil, true, 130, 0) ~= nil, "Unknown preset defaults to balanced")
assert(allowed("ECO", true, math.huge, 0) == nil)
assert(allowed("ECO", true, 0/0, 0) == nil)
assert(allowed("ECO", true, 10, -1) == nil)
local localMix = Audio.select("ECO", true, 900, true, 900)
assert(localMix and localMix.layers == 2 and localMix.volume == 1
    and localMix.highGain == 0 and localMix.midGain == 0,
    "Local shooter sound remains immediate regardless of other shots")
local rifleFirst = Audio.select("ECO", true, 0, true, 900, "AssaultRifle", false)
local rifleFollowUp = Audio.select("ECO", true, 0, true, 900, "AssaultRifle", true)
assert(rifleFirst.volume == 1 and rifleFollowUp.volume > 0.8 and rifleFollowUp.volume < 0.9)
assert(rifleFollowUp.layers == rifleFirst.layers, "Keep both layers on every local rifle shot")
assert(Audio.select("ECO", true, 0, true, 900, "Pistol", true).volume == 1)
assert(Audio.select("ECO", true, 20, false, 0, "AssaultRifle", true).volume == 1,
    "Remote gun audio is unaffected by local burst feedback")
-- Different weapons no longer broadcast identical acoustic reach.
local rifle = Audio.select("BALANCED", true, 120, false, 0, "AssaultRifle")
local pistol = Audio.select("BALANCED", true, 120, false, 0, "Pistol")
local shotgun = Audio.select("BALANCED", true, 120, false, 0, "Shotgun")
local knife = Audio.select("BALANCED", true, 120, false, 0, "Knife")
assert(rifle and rifle.maxDistance == 130)
assert(not pistol and not shotgun and not knife, "Compact weapons fall silent at range")
assert(Audio.select("BALANCED", true, 95, false, 0, "Pistol"))
assert(Audio.select("BALANCED", true, 48, false, 0, "Knife"))
assert(not Audio.select("BALANCED", true, 51, false, 0, "Knife"))
assert(Audio.select("ECO", true, 1000, true, 1000, "Knife").layers == 2,
    "Owner hears every own shot even outside the acoustic range")
assert(not Audio.select("ECO", true, 30, false, 8, "Sniper"),
    "Weapon-specific range must not bypass the global voice cap")
-- A single inexpensive collision probe is permitted for already-admitted
-- distant remote voices; the firing player's immediate mix never changes.
assert(not Audio.needsOcclusion(0, false))
assert(not Audio.needsOcclusion(11.99, false))
assert(Audio.needsOcclusion(12, false))
assert(Audio.needsOcclusion(120, false))
assert(not Audio.needsOcclusion(120, true))
assert(not Audio.needsOcclusion(math.huge, false))
assert(not Audio.needsOcclusion(0/0, false))
local clear = Audio.select("BALANCED", true, 50, false, 0, "AssaultRifle")
local covered = Audio.occludedMix(clear, true)
assert(covered and covered ~= clear, "Occlusion produces a new, independent mix")
assert(covered.layers == 1, "Cover removes the bright second layer")
assert(covered.volume == clear.volume * 0.40,
    "Cover is quieter but never completely silent")
assert(covered.highGain == -24 and covered.midGain == -12
    and covered.lowGain == -1,
    "Solid cover attenuates high frequencies rather than muting the shot")
assert(clear.highGain == 0 and clear.midGain == 0,
    "Clear-source audio EQ remains full-band")
assert(covered.maxDistance == clear.maxDistance
    and covered.lifetime == clear.lifetime and covered.maxVoices == clear.maxVoices,
    "Cover never raises distance, lifetime or voice allocations")
assert(clear.layers == 2 and clear.volume == 1, "Uncovered mix not mutated")
local farCovered = Audio.occludedMix(farMix, true)
assert(farCovered.layers == 1 and farCovered.highGain < farMix.highGain,
    "Occluded distant shots remain more muffled than clear distant ones")
assert(Audio.occludedMix(clear, false) == clear)
assert(Audio.occludedMix(nil, true) == nil)
-- Debris destroys the Roblox Instances, but an idle Lua table must no longer
-- keep them strongly referenced until another distant shot is played.
local a, b, c, d = {Parent = "workspace"}, {Parent = nil},
    {Parent = "workspace"}, {Parent = nil}
local active = {a, b, c, d}
assert(Audio.pruneEndedEmitters(active) == 2)
assert(#active == 2 and active[1] == a and active[2] == c,
    "Remove destroyed emitters while preserving live voice order")
assert(Audio.pruneEndedEmitters(active) == 2,
    "Repeated low-frequency idle sweeps must be idempotent")
assert(Audio.select("ECO", true, 30, false, #active),
    "Remaining remote voices still count toward the mobile budget")
a.Parent, c.Parent = nil, nil
assert(Audio.pruneEndedEmitters(active) == 0 and #active == 0,
    "After two-second Debris expiry and a quiet sweep, refs must be released")
assert(Audio.select("ECO", true, 30, false, #active),
    "Expired shots may not permanently exhaust remote voice admission")
assert(Audio.pruneEndedEmitters(nil) == 0)
local sparse = {{Parent = "workspace"}, false, {Parent = nil}}
assert(Audio.pruneEndedEmitters(sparse) == 1)
assert(type(sparse[1]) == "table" and sparse[1].Parent == "workspace")
-- Regression: at capacity, 8 destroyed voices would previously occupy the
-- entire mobile ECO budget until a new shot forced another cleanup.
local full = {}
for i = 1, 8 do full[i] = {Parent = true} end
assert(Audio.select("ECO", true, 20, false, #full) == nil)
for _, item in ipairs(full) do item.Parent = nil end
assert(Audio.pruneEndedEmitters(full) == 0)
assert(Audio.select("ECO", true, 20, false, #full))
print("IRON YARD spatial audio: cap, occlusion, idle dead-reference cleanup OK")
