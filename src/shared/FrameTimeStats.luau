-- IRON YARD / fixed-size frame-time statistics. Pure, no Roblox API.
local FrameTimeStats = {}
FrameTimeStats.DEFAULT_CAPACITY = 120
FrameTimeStats.DESKTOP_BUDGET_MS = 16.7
FrameTimeStats.TOUCH_BUDGET_MS = 33.3

function FrameTimeStats.create(capacity)
    local cap = math.floor(tonumber(capacity) or FrameTimeStats.DEFAULT_CAPACITY)
    if cap ~= cap or cap < 8 then cap = FrameTimeStats.DEFAULT_CAPACITY end
    return { capacity = cap, count = 0, index = 0, samples = {} }
end

function FrameTimeStats.push(state, dtMs)
    if type(state) ~= "table" or type(dtMs) ~= "number" or dtMs ~= dtMs
        or dtMs <= 0 or dtMs > 1000 then return false end
    local cap = state.capacity
    if type(cap) ~= "number" or cap < 1 then return false end
    state.index = state.index % cap + 1
    state.samples[state.index] = dtMs
    if state.count < cap then state.count += 1 end
    return true
end

function FrameTimeStats.percentile(state, fraction)
    local n = state.count
    if n <= 0 then return 0 end
    local f = math.clamp(tonumber(fraction) or 0.5, 0, 1)
    local copy = {}
    for i = 1, n do copy[i] = state.samples[i] end
    table.sort(copy)
    return copy[math.clamp(math.ceil(f * n), 1, n)]
end

function FrameTimeStats.summary(state)
    if type(state) ~= "table" or state.count <= 0 then
        return { count = 0, p50 = 0, p95 = 0, p99 = 0, worst = 0, avg = 0 }
    end
    local total, worst = 0, 0
    for i = 1, state.count do
        local value = state.samples[i]
        total += value
        if value > worst then worst = value end
    end
    return {
        count = state.count,
        p50 = FrameTimeStats.percentile(state, 0.50),
        p95 = FrameTimeStats.percentile(state, 0.95),
        p99 = FrameTimeStats.percentile(state, 0.99),
        worst = worst,
        avg = total / state.count,
    }
end

function FrameTimeStats.budgetMs(touch)
    return touch and FrameTimeStats.TOUCH_BUDGET_MS or FrameTimeStats.DESKTOP_BUDGET_MS
end

function FrameTimeStats.verdict(summary, touch)
    if type(summary) ~= "table" or (summary.count or 0) <= 0 then return false end
    return (summary.p95 or math.huge) <= FrameTimeStats.budgetMs(touch)
end

return FrameTimeStats
