-- Local presentation only. The ammo snapshot remains authoritative.
local Timeline = {}

function Timeline.elapsed(duration, deadline, serverNow)
    if type(deadline) ~= "number" or deadline <= 0 or deadline ~= deadline then return 0 end
    return math.clamp(duration - (deadline - serverNow), 0, duration)
end

-- Return only the most recent crossed cue after a slow frame.
function Timeline.cue(weapon, previous, progress, shells)
    if progress <= previous then return nil end
    if weapon == "Shotgun" then
        -- One seating click at the end of each visible shell insertion.
        local index = math.min(shells, math.floor((progress - 0.18) * shells / 0.70 + 0.18))
        if index < 1 then return nil end
        local beat = 0.18 + (index - 0.18) * 0.70 / shells
        if previous < beat then return "Shell" end
    elseif weapon == "AssaultRifle" or weapon == "Sniper" then
        if previous < 0.74 and progress >= 0.74 then return "Insert" end
        if previous < 0.30 and progress >= 0.30 then return "Release" end
    end
    return nil
end

return Timeline
