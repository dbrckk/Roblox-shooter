-- Local shot voices are bounded, reusable and never grow with fire duration.
local Audio = require("../src/shared/WeaponAudioPolicy")

local function eq(actual, expected, description)
    assert(actual == expected, description .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end

local voices = {}
local voice, index = Audio.claimLocalVoice(voices, 1)
assert(voice ~= nil and index == 1, "first local shot allocates slot 1")
eq(#voices, 1, "one voice after first shot")
eq(voice.busyUntil, 1 + Audio.LOCAL_VOICE_SECONDS, "voice lease is bounded")

-- A second shot at the same instant uses a second voice, not the busy first.
local second = Audio.claimLocalVoice(voices, 1)
assert(second ~= nil and second ~= voice, "overlapping shot uses another voice")
eq(#voices, 2, "two simultaneous voices")

-- Once the first lease elapsed it is reused instead of allocating another.
local reused = Audio.claimLocalVoice(voices, 1 + Audio.LOCAL_VOICE_SECONDS)
eq(reused, voice, "expired voice is reclaimed first")
eq(#voices, 2, "reclaim captures no new slot")

-- Fill the cap, then the oldest busy voice is recycled.
voices = {}
local firstVoice
local lastVoice
for i = 1, Audio.LOCAL_VOICE_COUNT do
    local claimed, slot = Audio.claimLocalVoice(voices, 10)
    assert(claimed ~= nil and slot == i, "fill slot " .. i)
    if i == 1 then firstVoice = claimed end
    lastVoice = claimed
end
eq(#voices, Audio.LOCAL_VOICE_COUNT, "voice pool reaches its cap")
local over = Audio.claimLocalVoice(voices, 10.01)
eq(over, firstVoice, "oldest busy voice is recycled at cap")
eq(#voices, Audio.LOCAL_VOICE_COUNT, "pool never grows past its cap")
assert(over ~= lastVoice, "newest voice is not stolen")

-- Long automatic burst: bounded allocations, always a voice available.
voices = {}
local accepted = 0
for shot = 1, 1000 do
    local now = shot * 0.082
    local claimed = Audio.claimLocalVoice(voices, now)
    if claimed then accepted += 1 end
    assert(#voices <= Audio.LOCAL_VOICE_COUNT, "cap respected over burst")
end
eq(accepted, 1000, "every burst shot receives a voice")
eq(#voices, Audio.LOCAL_VOICE_COUNT, "steady-state pool stays fixed")

-- Invalid inputs never mutate the pool or allocate.
local guarded = {}
eq(Audio.claimLocalVoice(nil, 1), nil, "nil pool rejected")
eq(Audio.claimLocalVoice(guarded, 0 / 0), nil, "NaN clock rejected")
eq(Audio.claimLocalVoice(guarded, math.huge), nil, "infinite clock rejected")
eq(Audio.claimLocalVoice(guarded, -1), nil, "negative clock rejected")
eq(Audio.claimLocalVoice(guarded, 1, 0), nil, "zero lease rejected")
eq(Audio.claimLocalVoice(guarded, 1, -0.5), nil, "negative lease rejected")
eq(Audio.claimLocalVoice(guarded, 1, 3), nil, "oversized lease rejected")
eq(Audio.claimLocalVoice(guarded, 1, 0 / 0), nil, "NaN lease rejected")
eq(#guarded, 0, "invalid calls allocate nothing")
local malformed = { "not a voice" }
eq(Audio.claimLocalVoice(malformed, 1), nil, "malformed pool rejected")
eq(#malformed, 1, "malformed pool untouched")

-- Existing spatial mix policy stays unchanged for the same local shots.
local localMix = Audio.select("ECO", true, 900, true, 900, "AssaultRifle", false)
assert(localMix and localMix.layers == 2 and localMix.lifetime == 2,
    "local shot mix remains two layers")

print("IRON YARD weapon audio voice pool: OK")
