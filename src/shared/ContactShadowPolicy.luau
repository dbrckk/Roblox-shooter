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

local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

-- Sorts the candidate list in place by squared distance from the camera eye,
-- then by discovery order. Each distance is computed once here: the client
-- never calls Workspace.CurrentCamera inside a comparison and allocates no
-- per-tick sort keys. Missing or invalid positions sort last.
local function closer(a, b)
    if a.distance ~= b.distance then return a.distance < b.distance end
    return a.order < b.order
end

function Policy.order(entries, eyeX, eyeY, eyeZ)
    if type(entries) ~= "table" then return 0 end
    local count = #entries
    if count == 0 then return 0 end
    for _, entry in ipairs(entries) do
        if type(entry) ~= "table" then return 0 end
    end
    local validEye = finite(eyeX) and finite(eyeY) and finite(eyeZ)
    for index, entry in ipairs(entries) do
        entry.order = index
        local root = entry.root
        local position = root and root.Position
        if validEye and position ~= nil
            and finite(position.X) and finite(position.Y) and finite(position.Z) then
            local dx = position.X - eyeX
            local dy = position.Y - eyeY
            local dz = position.Z - eyeZ
            entry.distance = dx * dx + dy * dy + dz * dz
        else
            entry.distance = math.huge
        end
    end
    table.sort(entries, closer)
    return count
end

return Policy
