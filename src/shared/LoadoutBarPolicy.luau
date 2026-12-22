-- IRON YARD / pure desktop arsenal-strip labels.
-- Presentation only: slot order and keys mirror WeaponConfig.Order.
local LoadoutBarPolicy = {}

LoadoutBarPolicy.MAX_SLOTS = 5

local LABELS = {
    AssaultRifle = "AR",
    Pistol = "PISTOL",
    Shotgun = "B-8",
    Sniper = "SNIP",
    Knife = "KNIFE",
    VectorSMG = "VX-9",
    Marksman = "DR-12",
    Revolver = "H-40",
}

local function cleanId(value)
    return type(value) == "string" and value ~= "" and value or nil
end

function LoadoutBarPolicy.label(weaponId)
    local id = cleanId(weaponId)
    if id and LABELS[id] then return LABELS[id] end
    return "SLOT"
end

-- Returns validated display slots in the authoritative weapon order. The
-- number key stays the real 1-based slot, even when an unknown id appears.
function LoadoutBarPolicy.slots(order)
    local slots = {}
    if type(order) ~= "table" then return slots end
    for index = 1, math.min(#order, LoadoutBarPolicy.MAX_SLOTS) do
        local id = cleanId(order[index])
        if id then
            slots[#slots + 1] = {
                index = index,
                weaponId = id,
                label = LoadoutBarPolicy.label(id),
                key = tostring(index),
            }
        end
    end
    return slots
end

function LoadoutBarPolicy.activeIndex(order, currentWeaponId)
    if type(order) ~= "table" then return nil end
    for index = 1, math.min(#order, LoadoutBarPolicy.MAX_SLOTS) do
        if order[index] == currentWeaponId then return index end
    end
    return nil
end

return LoadoutBarPolicy
