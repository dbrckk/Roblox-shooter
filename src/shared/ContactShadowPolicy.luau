-- IRON YARD / pure contact-shadow budgets. Visual only, no gameplay reads.
local Policy = { MAX_BLOBS = 8, INTERVAL = 0.1 }
local BUDGET = {
    ["ECO|false"] = 0, ["ECO|true"] = 0,
    ["BALANCED|false"] = 4, ["QUALITY|false"] = 6,
    ["BALANCED|true"] = 2, ["QUALITY|true"] = 2,
}
local function bucket(preset, isTouch)
    if preset == "ECO" then return "ECO|false" end
    if preset == "QUALITY" then return "QUALITY|" .. tostring(isTouch == true) end
    return "BALANCED|" .. tostring(isTouch == true)
end
function Policy.budget(preset, isTouch) return BUDGET[bucket(preset, isTouch)] or 0 end
function Policy.shouldUpdate(now, lastAt)
    if type(now) ~= "number" or type(lastAt) ~= "number" then return true end
    return now - lastAt >= Policy.INTERVAL
end
function Policy.opacity(preset)
    if preset == "QUALITY" then return 0.34 end
    return 0.22
end
return Policy
