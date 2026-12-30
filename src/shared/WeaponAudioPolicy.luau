-- IRON YARD / purely local, performance-budgeted three-dimensional gun audio.
-- Rules never affect authoritative shots, combat detection or damage.
local Audio = {}

local function finite(n)
    return type(n) == "number" and n == n
        and n > -math.huge and n < math.huge
end

local LEVELS = {
    ECO = { mobileDistance = 95, pcDistance = 125, mobileVoices = 8, pcVoices = 12 },
    BALANCED = { mobileDistance = 130, pcDistance = 175, mobileVoices = 12, pcVoices = 18 },
    QUALITY = { mobileDistance = 155, pcDistance = 205, mobileVoices = 16, pcVoices = 24 },
}

-- Acoustic reach differs by weapon, but never increases the device's
-- global maximum audible range or active emitter cap.
local REACH = {
    AssaultRifle = 1.0,
    Pistol = 0.75,
    VectorSMG = 0.81, Marksman = 1, Revolver = 0.94,
    Shotgun = 0.90,
    Sniper = 1.0,
    Knife = 0.38,
}

-- Local shooter shots reuse a fixed set of emitter/sound voices instead of
-- creating and Debris-destroying a Part plus several Sounds per bullet.
Audio.LOCAL_VOICE_COUNT = 8
Audio.LOCAL_VOICE_SECONDS = 0.65

-- Claim one bounded local shot voice. A free voice is preferred, otherwise
-- the oldest busy voice is recycled; the table never grows past the cap.
function Audio.claimLocalVoice(voices, now, seconds)
    if type(voices) ~= "table" or not finite(now) or now < 0 then return nil end
    for _, voice in ipairs(voices) do
        if type(voice) ~= "table" then return nil end
    end
    local duration = seconds == nil and Audio.LOCAL_VOICE_SECONDS or seconds
    if not finite(duration) or duration <= 0 or duration > 2 then return nil end
    local freeIndex
    local oldestIndex, oldestUntil
    for index = 1, #voices do
        local busyUntil = voices[index].busyUntil
        if not finite(busyUntil) or busyUntil <= now then
            freeIndex = index
            break
        end
        if not oldestIndex or busyUntil < oldestUntil then
            oldestIndex, oldestUntil = index, busyUntil
        end
    end
    if not freeIndex then
        if #voices < Audio.LOCAL_VOICE_COUNT then
            voices[#voices + 1] = {}
            freeIndex = #voices
        else
            freeIndex = oldestIndex
        end
    end
    if not freeIndex then return nil end
    local voice = voices[freeIndex]
    voice.busyUntil = now + duration
    voice.claimedAt = now
    return voice, freeIndex
end

function Audio.select(preset, mobile, distance, localShot, activeVoices, weaponId, followUp)
    if localShot then
        -- Your weapon sound must never be gated by other players' audio.
        local volume = (weaponId == "AssaultRifle" or weaponId == "VectorSMG") and followUp == true and 0.86 or 1
        return { layers = 2, volume = volume, maxDistance = 160,
            lifetime = 2, maxVoices = math.huge,
            lowGain = 0, midGain = 0, highGain = 0 }
    end
    if not finite(distance) or distance < 0
        or not finite(activeVoices) or activeVoices < 0 then return nil end
    local level = LEVELS[preset] or LEVELS.BALANCED
    local maxDistance = (mobile and level.mobileDistance or level.pcDistance)
        * (REACH[weaponId] or 1)
    local maxVoices = mobile and level.mobileVoices or level.pcVoices
    if distance > maxDistance or activeVoices >= maxVoices then return nil end
    local far = distance > maxDistance * 0.68
    return {
        layers = far and 1 or 2,
        volume = far and 0.75 or 1,
        maxDistance = maxDistance,
        lifetime = 2,
        maxVoices = maxVoices,
        -- Distant shots lose high frequencies, not just loudness.
        -- Closer shots keep their full spectrum.
        lowGain = 0,
        midGain = far and -3 or 0,
        highGain = far and -10 or 0,
    }
end

-- Roblox Debris destroys the short-lived remote audio Part after playback,
-- but the local Lua list would otherwise retain that destroyed Instance until
-- ANOTHER remote shot. Reap dead references also during quiet lobby periods.
-- Caller invokes this on the existing 1.2s weapon/LOD poll and before a
-- new remote voice admission. No new task, connection or audio interruption.
-- The table remains dense so the device's active-voice budget stays correct.
function Audio.pruneEndedEmitters(emitters)
    if type(emitters) ~= "table" then return 0 end
    for i = #emitters, 1, -1 do
        local emitter = emitters[i]
        local kind = type(emitter)
        if (kind ~= "userdata" and kind ~= "table")
            or emitter.Parent == nil then
            table.remove(emitters, i)
        end
    end
    return #emitters
end

-- One WORLD geometry probe per admitted remote shot (not per frame).
-- Ignore players/NPCs in the caller so a body between shooter and listener
-- is not mistaken for a concrete wall. Very close shots stay unfiltered.
function Audio.needsOcclusion(distance, localShot)
    return not localShot and finite(distance) and distance >= 12
end

-- Conservative, non-mutating acoustic cover mix. An obstructed gunshot
-- remains audible but has a quieter, less sharp, single-layer sound.
-- The server still owns firing/visibility/damage; this is cosmetic only.
function Audio.occludedMix(mix, blocked)
    if type(mix) ~= "table" or blocked ~= true then return mix end
    return {
        layers = 1,
        volume = mix.volume * 0.40,
        maxDistance = mix.maxDistance,
        lifetime = mix.lifetime,
        maxVoices = mix.maxVoices,
        -- Structural cover masks transients and midrange; lows travel.
        lowGain = -1,
        midGain = -12,
        highGain = -24,
    }
end

return Audio
