-- Owner/Studio PERF sampler. The client clock measures both ends.
local WeaponConfig = if script then require(script.Parent:WaitForChild("WeaponConfig")) else require("./WeaponConfig")
local Metrics = {}
local SAMPLE_COUNT = 48
local PENDING_COUNT = 64
local MAX_POSE_SECONDS = 0.5
local MAX_HIT_SECONDS = 3

local enabled = false
local sequence = 0
local poseShot = nil
local pending = {}
local samples = {}

local function validTime(now)
    return type(now) == "number" and now >= 0 and now < math.huge
end

function Metrics.cancelPose()
    poseShot = nil
end

function Metrics.clearPending()
    Metrics.cancelPose()
    table.clear(pending)
end

function Metrics.clear()
    Metrics.clearPending()
    table.clear(samples)
end

function Metrics.enable(value)
    enabled = value == true
    Metrics.clear()
end

function Metrics.start(weaponId, now)
    if not enabled or not validTime(now) or not WeaponConfig.isValid(weaponId) then return nil end
    sequence += 1
    local shot = { id = sequence, weaponId = weaponId, started = now }
    pending[sequence % PENDING_COUNT + 1] = shot
    poseShot = shot
    return sequence
end

local function record(weaponId, kind, milliseconds)
    local weapon = samples[weaponId]
    if not weapon then
        weapon = {}
        samples[weaponId] = weapon
    end
    local series = weapon[kind]
    if not series then
        series = { values = {}, nextSlot = 1 }
        weapon[kind] = series
    end
    series.values[series.nextSlot] = milliseconds
    series.nextSlot = series.nextSlot % SAMPLE_COUNT + 1
end

function Metrics.present(now)
    local shot = poseShot
    if not shot then return false end
    poseShot = nil
    if not validTime(now) then return false end
    local elapsed = now - shot.started
    if elapsed < 0 or elapsed > MAX_POSE_SECONDS then return false end
    record(shot.weaponId, "pose", elapsed * 1000)
    return true
end

function Metrics.hit(id, weaponId, now)
    if not enabled or not validTime(id) or id % 1 ~= 0 or not validTime(now) then return false end
    local slot = id % PENDING_COUNT + 1
    local shot = pending[slot]
    if not shot or shot.id ~= id or shot.weaponId ~= weaponId then return false end
    pending[slot] = nil
    local elapsed = now - shot.started
    if elapsed < 0 or elapsed > MAX_HIT_SECONDS then return false end
    record(weaponId, "hit", elapsed * 1000)
    return true
end

local function summary(series)
    if not series then return nil end
    local sorted = table.clone(series.values)
    table.sort(sorted)
    local count = #sorted
    return {
        count = count,
        p50 = sorted[math.ceil(count * 0.50)],
        p95 = sorted[math.ceil(count * 0.95)],
    }
end

function Metrics.snapshot()
    if not enabled then return nil end
    local snapshot = {}
    for weaponId, weapon in pairs(samples) do
        snapshot[weaponId] = { pose = summary(weapon.pose), hit = summary(weapon.hit) }
    end
    return snapshot
end

return Metrics
