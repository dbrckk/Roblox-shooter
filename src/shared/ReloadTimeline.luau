-- Local presentation only. The ammo snapshot remains authoritative.
local Timeline = {}

-- Shared with the B-8 viewmodel so a seating sound uses the same beat
-- as the last visible frame of the insertion.
Timeline.SHELL_START = 0.18
Timeline.SHELL_SPAN = 0.70
Timeline.SHELL_VISIBLE_FROM = 0.10
Timeline.SHELL_SEATED = 0.88

function Timeline.hasDeadline(deadline)
    return type(deadline) == "number" and deadline > 0 and deadline < math.huge
end

function Timeline.elapsed(duration, deadline, serverNow)
    if not Timeline.hasDeadline(deadline) then return 0 end
    return math.clamp(duration - (deadline - serverNow), 0, duration)
end

function Timeline.progress(duration, deadline, serverNow)
    return Timeline.elapsed(duration, deadline, serverNow) / duration
end

-- Return only the most recent crossed cue after a slow frame.
function Timeline.cue(weapon, previous, progress, shells)
    if progress <= previous then return nil end
    if weapon == "Shotgun" then
        -- One seating click at the end of each visible shell insertion.
        local interval = Timeline.SHELL_SPAN / shells
        for index = shells, 1, -1 do
            local beat = Timeline.SHELL_START + (index - 1 + Timeline.SHELL_SEATED) * interval
            if progress >= beat then
                return previous < beat and "Shell" or nil
            end
        end
    elseif weapon == "AssaultRifle" or weapon == "Sniper" then
        if previous < 0.74 and progress >= 0.74 then return "Insert" end
        if previous < 0.30 and progress >= 0.30 then return "Release" end
    end
    return nil
end

return Timeline
