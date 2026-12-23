-- IRON YARD / supported match formats. Pure data for hub, server, results.
local ModeCatalog = {}
ModeCatalog.Order = { "FFA", "GUN_GAME", "DUEL", "TEAM2", "RANKED" }
ModeCatalog.Defs = {
    FFA = { id = "FFA", label = { en = "FREE-FOR-ALL", fr = "MÊLÉE GÉNÉRALE" },
        kind = "public", teamSize = 1, teams = 0, winLimit = 15, objective = "ELIMINATIONS" },
    GUN_GAME = { id = "GUN_GAME", label = { en = "GUN GAME", fr = "GUN GAME" },
        kind = "public_variant", teamSize = 1, teams = 0, winLimit = 1, objective = "LADDER" },
    DUEL = { id = "DUEL", label = { en = "1v1 DUEL", fr = "DUEL 1v1" },
        kind = "reserved", teamSize = 1, teams = 2, winLimit = 5, objective = "ROUNDS" },
    TEAM2 = { id = "TEAM2", label = { en = "2v2 DUEL", fr = "DUEL 2v2" },
        kind = "reserved", teamSize = 2, teams = 2, winLimit = 5, objective = "ROUNDS" },
    RANKED = { id = "RANKED", label = { en = "RANKED 1v1", fr = "CLASSÉ 1v1" },
        kind = "ranked", teamSize = 1, teams = 2, winLimit = 5, objective = "ELO" },
}

function ModeCatalog.get(id) return type(id) == "string" and ModeCatalog.Defs[id] or nil end

function ModeCatalog.isPublic(id)
    local def = ModeCatalog.get(id)
    return def ~= nil and (def.kind == "public" or def.kind == "public_variant")
end

function ModeCatalog.label(id, language)
    local def = ModeCatalog.get(id)
    if not def then return nil end
    return language == "FR" and def.label.fr or def.label.en
end

function ModeCatalog.forKind(kind)
    local list = {}
    for _, id in ipairs(ModeCatalog.Order) do
        if ModeCatalog.Defs[id].kind == kind then table.insert(list, id) end
    end
    return list
end

return ModeCatalog
