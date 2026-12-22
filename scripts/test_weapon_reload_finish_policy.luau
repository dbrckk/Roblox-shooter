-- A client-only slide/handle rack is allowed only after real server refill.
local R = require("../src/shared/WeaponReloadFinishPolicy")
assert(R.confirmed("Pistol", true, false, 0, 15, 15))
assert(R.confirmed("AssaultRifle", true, false, 7, 30, 30))
assert(not R.confirmed("Shotgun", true, false, 0, 8, 8))
assert(R.confirmed("Sniper", true, false, 0, 5, 5))
assert(R.confirmed("Sniper", true, false, 3, 5, 5))
assert(not R.confirmed("Sniper", true, false, 5, 5, 5))
assert(not R.confirmed("Sniper", true, false, 3, 3, 5))
assert(not R.confirmed("Sniper", false, false, 0, 5, 5))
assert(not R.confirmed("Sniper", true, true, 0, 5, 5))
assert(not R.confirmed("Sniper", true, false, 0, 6, 5))
assert(not R.confirmed("Pistol", true, false, 15, 15, 15))
assert(not R.confirmed("Pistol", true, false, 7, 7, 15))
assert(not R.confirmed("Pistol", false, false, 0, 15, 15))
assert(not R.confirmed("Pistol", true, true, 0, 15, 15))
assert(not R.confirmed("Pistol", true, false, nil, 15, 15))
assert(not R.confirmed("Pistol", true, false, 0, nil, 15))
assert(not R.confirmed("Pistol", true, false, 0, 16, 15))
assert(not R.confirmed("Pistol", true, false, -1, 15, 15))
assert(not R.confirmed("Pistol", true, false, 0, 3.5, 15))
assert(not R.confirmed("Pistol", true, false, 0, 15, 15.5))
for _, v in ipairs({0/0, math.huge, -math.huge, "bad"}) do
    assert(not R.confirmed("Pistol", true, false, v, 15, 15))
    assert(not R.confirmed("Pistol", true, false, 0, v, 15))
    assert(not R.confirmed("Pistol", true, false, 0, 15, v))
    assert(R.sample("Pistol", v, false) == 0)
end
assert(R.sample("Pistol", -1, false) == 0)
assert(R.sample("Pistol", 0, false) == 0)
assert(R.sample("Pistol", 0.11, false) > 0.5)
assert(R.sample("Pistol", 0.16, false) > 0.98)
assert(R.sample("Pistol", 0.24, false) > 0.3)
assert(R.sample("Pistol", R.DURATION, false) == 0)
assert(R.sample("Pistol", 0.16, true) == 0)
assert(R.sample("AssaultRifle", 0.16, false) > 0.98)
for _, id in ipairs({"Sniper", "Shotgun", "Knife", "Unknown"}) do
    assert(R.sample(id, 0.16, false) == 0)
end
local prev=0
for i=0,320 do
    local v=R.sample("Pistol", i/1000, false)
    assert(v>=0 and v<=1 and math.abs(v-prev)<0.035)
    prev=v
end
print("IRON YARD server-confirmed pistol/AR rack and sniper bolt gate, cancel and invalid snapshots OK")

local Timeline = require("../src/shared/ReloadTimeline")
for _, delay in ipairs({0, 0.05, 0.1, 0.2}) do
    for _, duration in ipairs({2.15, 2.55, 2.7}) do
        assert(math.abs(Timeline.elapsed(duration, 100 + duration, 100 + delay) - delay) < 1e-6)
    end
end
assert(Timeline.elapsed(2, 10, 11) == 2)
assert(Timeline.elapsed(2, nil, 11) == 0)
for _, hz in ipairs({20, 30, 60, 120}) do
    for shells = 1, 6 do
        local clicks = 0
        local previous = 0
        for frame = 1, math.ceil(2.55 * hz) do
            local progress = frame / (2.55 * hz)
            if Timeline.cue("Shotgun", previous, progress, shells) then clicks += 1 end
            previous = progress
        end
        assert(clicks == shells, tostring(hz).." Hz / "..shells.." shells")
    end
end
assert(Timeline.cue("AssaultRifle", 0.1, 0.8, 1) == "Insert")
assert(Timeline.cue("Sniper", 0.33, 0.34, 1) == nil)
assert(Timeline.cue("Shotgun", 0.8, 0.8, 6) == nil)

local Shell = require("../src/shared/ShotgunReloadVisual")
for shells = 1, 6 do
    for index = 1, shells do
        local beat = Timeline.SHELL_START + (index - 1 + Timeline.SHELL_SEATED) * (Timeline.SHELL_SPAN / shells)
        assert(Shell.phase(beat - 0.00001, shells) > 0.999)
        assert(Timeline.cue("Shotgun", beat - 0.00002, beat - 0.00001, shells) == nil)
        assert(Timeline.cue("Shotgun", beat - 0.00001, beat + 0.00001, shells) == "Shell")
        assert(Shell.phase(beat + 0.00001, shells) == -1)
    end
end
assert(Timeline.progress(2, 102, 101) == 0.5)
assert(Timeline.progress(2, 102, 103) == 1)
assert(Timeline.progress(2, math.huge, 101) == 0)
