local Cosmetics = if script then require(script.Parent:WaitForChild("Cosmetics")) else require("./Cosmetics")
local Shop = {}
Shop.OFFER_COUNT = 4
Shop.DISCOUNT = 0.7

local function day(unix) return math.floor(unix / 86400) end

local function catalog()
    local list = {}
    for _, item in ipairs(Cosmetics.Items) do
        if item.price > 0 then table.insert(list, item.id) end
    end
    table.sort(list)
    return list
end

function Shop.offers(unix)
    local list = catalog()
    local index = day(unix) * 7
    local offers, used = {}, {}
    for slot = 1, math.min(Shop.OFFER_COUNT, #list) do
        local candidate = (index + slot * 13) % #list + 1
        while used[list[candidate]] do candidate = candidate % #list + 1 end
        used[list[candidate]] = true
        local item = Cosmetics.get(list[candidate])
        local price = item.price
        if slot == 1 then price = math.max(1, math.floor(item.price * Shop.DISCOUNT + 0.5)) end
        table.insert(offers, { itemId = item.id, price = price, basePrice = item.price })
    end
    return offers
end

function Shop.priceFor(itemId, unix)
    local item = Cosmetics.get(itemId)
    if not item or item.price <= 0 or type(unix) ~= "number" then return nil end
    for _, offer in ipairs(Shop.offers(unix)) do
        if offer.itemId == itemId then return offer.price end
    end
    return item.price
end

return Shop
