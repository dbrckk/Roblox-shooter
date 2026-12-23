-- IRON YARD / cosmetic-only catalog. Pure data, no Roblox APIs.
local Cosmetics = {}

Cosmetics.Slots = { "Wrap", "Charm", "Finisher" }
Cosmetics.Rarity = { Common = 60, Rare = 28, Epic = 10, Legendary = 2 }

local items = {
    { id = "Wrap_Standard", slot = "Wrap", name = "FACTORY STANDARD", rarity = "Common", price = 0,
      colors = { { 64, 74, 82 }, { 44, 52, 59 }, { 112, 127, 89 } } },
    { id = "Wrap_Hazard", slot = "Wrap", name = "HAZARD STRIPE", rarity = "Common", price = 250,
      colors = { { 214, 168, 42 }, { 42, 46, 49 }, { 236, 205, 93 } } },
    { id = "Wrap_Arctic", slot = "Wrap", name = "ARCTIC CONVOY", rarity = "Common", price = 400,
      colors = { { 205, 214, 216 }, { 131, 147, 155 }, { 121, 196, 214 } } },
    { id = "Wrap_Crimson", slot = "Wrap", name = "CRIMSON CARGO", rarity = "Rare", price = 700,
      colors = { { 122, 44, 44 }, { 66, 34, 34 }, { 224, 104, 84 } } },
    { id = "Wrap_Toxic", slot = "Wrap", name = "TOXIC FREIGHT", rarity = "Rare", price = 700,
      colors = { { 56, 92, 62 }, { 34, 52, 38 }, { 160, 226, 112 } } },
    { id = "Wrap_Gilded", slot = "Wrap", name = "GILDED MANIFEST", rarity = "Epic", price = 1400,
      colors = { { 118, 92, 46 }, { 74, 58, 34 }, { 245, 198, 92 } } },
    { id = "Wrap_Obsidian", slot = "Wrap", name = "OBSIDIAN LINE", rarity = "Epic", price = 1800,
      colors = { { 30, 32, 38 }, { 18, 19, 23 }, { 140, 132, 220 } } },
    { id = "Charm_None", slot = "Charm", name = "NO CHARM", rarity = "Common", price = 0,
      colors = { 0, 0, 0 } },
    { id = "Charm_Tag", slot = "Charm", name = "FREIGHT TAG", rarity = "Common", price = 180,
      colors = { 236, 193, 85 } },
    { id = "Charm_Brass", slot = "Charm", name = "BRASS CASING", rarity = "Rare", price = 420,
      colors = { 197, 148, 62 } },
    { id = "Charm_Wrench", slot = "Charm", name = "PIT WRENCH", rarity = "Rare", price = 480,
      colors = { 148, 160, 166 } },
    { id = "Charm_Crown", slot = "Charm", name = "YARD CROWN", rarity = "Legendary", price = 2600,
      colors = { 255, 214, 96 } },
    { id = "Finisher_Standard", slot = "Finisher", name = "STANDARD SIGN-OFF", rarity = "Common", price = 0,
      colors = { 112, 127, 89 } },
    { id = "Finisher_Stamp", slot = "Finisher", name = "CLEARED STAMP", rarity = "Rare", price = 900,
      colors = { 125, 217, 217 } },
    { id = "Finisher_Gantry", slot = "Finisher", name = "GANTRY DROP", rarity = "Epic", price = 1600,
      colors = { 251, 187, 86 } },
    { id = "Finisher_Meltdown", slot = "Finisher", name = "MELTDOWN", rarity = "Legendary", price = 3200,
      colors = { 255, 110, 64 } },
}

Cosmetics.Items = items
Cosmetics.ById = {}
Cosmetics.Defaults = {}
for _, item in ipairs(items) do
    assert(not Cosmetics.ById[item.id], "Duplicate cosmetic id " .. item.id)
    Cosmetics.ById[item.id] = item
    if item.price == 0 then
        assert(Cosmetics.Defaults[item.slot] == nil, "Two defaults for " .. item.slot)
        Cosmetics.Defaults[item.slot] = item.id
    end
end
for _, slot in ipairs(Cosmetics.Slots) do
    assert(Cosmetics.Defaults[slot], "Missing default for " .. slot)
end

function Cosmetics.get(id)
    return type(id) == "string" and Cosmetics.ById[id] or nil
end

function Cosmetics.isDefault(id)
    local item = Cosmetics.get(id)
    return item ~= nil and item.price == 0
end

function Cosmetics.swatch(id)
    local item = Cosmetics.get(id)
    if not item or type(item.colors) ~= "table" then return nil end
    local out = {}
    if type(item.colors[1]) == "table" then
        for i = 1, 3 do
            local c = item.colors[i]
            if type(c) == "table" then out[i] = { c[1], c[2], c[3] } end
        end
    else
        out[1] = { item.colors[1], item.colors[2], item.colors[3] }
    end
    return out
end

function Cosmetics.forSlot(slot)
    local list = {}
    for _, item in ipairs(items) do
        if item.slot == slot then table.insert(list, item) end
    end
    return list
end

function Cosmetics.owned(state, id)
    return Cosmetics.isDefault(id) or (type(state.owned) == "table" and state.owned[id] == true)
end

function Cosmetics.equipped(state, slot)
    local chosen = type(state.equipped) == "table" and state.equipped[slot] or nil
    if chosen and Cosmetics.owned(state, chosen) then
        local item = Cosmetics.get(chosen)
        if item and item.slot == slot then return item end
    end
    return Cosmetics.get(Cosmetics.Defaults[slot])
end

function Cosmetics.encodeOwned(owned)
    local list = {}
    for id, flag in pairs(owned or {}) do
        if flag == true and Cosmetics.ById[id] and not Cosmetics.isDefault(id) then
            table.insert(list, id)
        end
    end
    table.sort(list)
    return table.concat(list, ",")
end

return Cosmetics
