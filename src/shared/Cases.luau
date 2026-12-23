local Cosmetics = if script then require(script.Parent:WaitForChild("Cosmetics")) else require("./Cosmetics")
local Cases = {}
Cases.Defs = {
    SalvageCrate = { id = "SalvageCrate", name = "SALVAGE CRATE", price = 200, refund = 60,
        items = { "Wrap_Hazard", "Wrap_Arctic", "Charm_Tag", "Charm_Brass", "Finisher_Stamp" } },
    FoundryCrate = { id = "FoundryCrate", name = "FOUNDRY CRATE", price = 650, refund = 180,
        items = { "Wrap_Crimson", "Wrap_Toxic", "Wrap_Gilded", "Wrap_Obsidian",
                  "Charm_Wrench", "Charm_Crown", "Finisher_Gantry", "Finisher_Meltdown" } },
}

function Cases.get(id) return type(id) == "string" and Cases.Defs[id] or nil end

-- Deterministic weighted pick, roll in [0, 1). The server generates the roll.
function Cases.pick(id, roll)
    local def = Cases.get(id)
    if not def or type(roll) ~= "number" or roll ~= roll then return nil end
    if roll < 0 then roll = 0 elseif roll >= 1 then roll = 0.999999 end
    local total = 0
    for _, itemId in ipairs(def.items) do
        local item = Cosmetics.get(itemId)
        total += (item and Cosmetics.Rarity[item.rarity]) or 0
    end
    if total <= 0 then return nil end
    local target, acc = roll * total, 0
    for _, itemId in ipairs(def.items) do
        local item = Cosmetics.get(itemId)
        acc += (item and Cosmetics.Rarity[item.rarity]) or 0
        if target < acc then return itemId end
    end
    return def.items[#def.items]
end

return Cases
