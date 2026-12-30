-- IRON YARD / pure free-list for the elimination ticker rows.
-- The feed recycles a fixed set of GUI rows instead of building ~10 Instances
-- per elimination. No Roblox service: executable in plain Luau CI.
local Pool = {}

Pool.MAX_CAPACITY = 8

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

function Pool.create(capacity)
    if not finite(capacity) or capacity < 0 then capacity = 0 end
    capacity = math.min(math.floor(capacity), Pool.MAX_CAPACITY)
    return { capacity = capacity, active = {} }
end

-- First free slot, or nil when every slot is displayed.
function Pool.acquire(state)
    if type(state) ~= "table" or type(state.active) ~= "table" then return nil end
    for index = 1, state.capacity do
        if state.active[index] ~= true then
            state.active[index] = true
            return index
        end
    end
    return nil
end

-- Releases a slot only once: a stale token can never free a row that a newer
-- elimination already owns.
function Pool.release(state, index)
    if type(state) ~= "table" or type(state.active) ~= "table" then return false end
    if not finite(index) or index < 1 or index > state.capacity or index % 1 ~= 0 then
        return false
    end
    if state.active[index] ~= true then return false end
    state.active[index] = nil
    return true
end

function Pool.count(state)
    if type(state) ~= "table" or type(state.active) ~= "table" then return 0 end
    local total = 0
    for index = 1, state.capacity do
        if state.active[index] == true then total += 1 end
    end
    return total
end

function Pool.reset(state)
    if type(state) ~= "table" or type(state.active) ~= "table" then return end
    table.clear(state.active)
end

return Pool
