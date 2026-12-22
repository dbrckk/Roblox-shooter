-- The source server owns queue order and both players' consent.
local Queue = {}

function Queue.pair(entries, order, available)
    local firstSearch = {}
    local eligible = {}
    for _, player in ipairs(order) do
        if entries[player] and not entries[player].teamInvite
            and not entries[player].teammate and available(player) then eligible[player] = true end
    end
    for _, player in ipairs(order) do
        if not eligible[player] then continue end
        local target = entries[player].target
        if target then
            if eligible[target] and entries[target].target == player then return player, target end
        else
            local pool=entries[player].rated and "rated" or "open"
            if firstSearch[pool] then return firstSearch[pool],player end
            firstSearch[pool]=player
        end
    end
    return nil
end

return Queue
