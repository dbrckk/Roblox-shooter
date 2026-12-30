local P = require("../src/shared/ModeRequestPolicy")
local function eq(a, e, n) assert(a == e, (n or "value") .. ": attendu " .. tostring(e) .. ", reçu " .. tostring(a)) end

-- Strict majority of the eligible humans, bounded by the fixed ceiling.
eq(P.WINDOW, 45, "fenêtre de vote")
eq(P.MAX_VOTERS, 24, "plafond de votants")
for _, case in ipairs({ { 1, 1 }, { 2, 2 }, { 3, 2 }, { 4, 3 }, { 5, 3 }, { 8, 5 }, { 24, 13 }, { 40, 13 } }) do
    eq(P.required(case[1]), case[2], "majorité pour " .. case[1])
end
eq(P.required(0), nil, "zéro votant")
eq(P.required(-3), nil, "votants négatifs")
eq(P.required(2.5), nil, "votants fractionnaires")
eq(P.required(nil), nil, "votants absents")
eq(P.required(0 / 0), nil, "votants NaN")
assert(P.isSupported("FFA") and P.isSupported("GUN_GAME"), "modes publics")
assert(not P.isSupported("DUEL") and not P.isSupported(nil) and not P.isSupported(3), "modes refusés")

-- Solo: one eligible human still decides immediately, nothing is stored.
local solo = P.new()
local outcome = P.request(solo, 1, "GUN_GAME", 1, 100, "FFA")
eq(outcome.status, "APPLY", "solo immédiat")
eq(outcome.mode, "GUN_GAME", "mode solo")
eq(outcome.count, 1, "compte solo")
eq(outcome.needed, 1, "majorité solo")
eq(next(solo.votes), nil, "aucun vote conservé en solo")
eq(P.summary(solo, 100, 1), nil, "aucun résumé en solo")

-- The mode already active needs no vote and cannot be used to fake one.
local current = P.new()
local same = P.request(current, 1, "FFA", 3, 10, "FFA")
eq(same.status, "CURRENT", "mode déjà actif")
eq(next(current.votes), nil, "aucun vote enregistré pour le mode actif")
eq(P.summary(current, 10, 3), nil, "aucun résumé pour le mode actif")

-- Two players: a single request cannot impose a mode on the other one.
local pair = P.new()
local first = P.request(pair, 1, "GUN_GAME", 2, 10, "FFA")
eq(first.status, "VOTE", "premier vote sur deux joueurs")
eq(first.count, 1, "compte 1/2")
eq(first.needed, 2, "majorité 2/2")
local summaryMode, summaryCount, summaryNeeded = P.summary(pair, 11, 2)
eq(summaryMode, "GUN_GAME", "résumé du vote en attente")
eq(summaryCount, 1, "résumé compte")
eq(summaryNeeded, 2, "résumé majorité")
-- Repeating the same vote never counts twice and never extends the window.
local repeatVote = P.request(pair, 1, "GUN_GAME", 2, 30, "FFA")
eq(repeatVote.status, "VOTE", "vote répété")
eq(repeatVote.count, 1, "vote répété non compté deux fois")
local second = P.request(pair, 2, "GUN_GAME", 2, 32, "FFA")
eq(second.status, "APPLY", "majorité atteinte")
eq(second.count, 2, "compte final 2/2")
eq(second.mode, "GUN_GAME", "mode appliqué")
eq(next(pair.votes), nil, "votes effacés après application")
eq(P.summary(pair, 33, 2), nil, "aucun résumé après application")

-- Three players: two agreeing players reach the strict majority.
local trio = P.new()
eq(P.request(trio, 10, "GUN_GAME", 3, 50, "FFA").status, "VOTE", "1/2 sur trois")
eq(P.request(trio, 11, "GUN_GAME", 3, 51, "FFA").status, "APPLY", "2/2 sur trois")
eq(next(trio.votes), nil, "votes effacés sur trois joueurs")

-- A departing voter cannot complete another player's majority.
local present = { [1] = true, [2] = true, [3] = true }
local isPresent = function(userId) return present[userId] == true end
local leaving = P.new()
eq(P.request(leaving, 1, "GUN_GAME", 3, 60, "FFA", isPresent).status, "VOTE", "vote avant départ")
present[1] = nil
local afterLeave = P.request(leaving, 2, "GUN_GAME", 2, 61, "FFA", isPresent)
eq(afterLeave.status, "VOTE", "votant parti non compté")
eq(afterLeave.count, 1, "seul le vote restant compte")
eq(afterLeave.needed, 2, "majorité recalculée pour deux joueurs")
eq(P.summary(leaving, 62, 2, isPresent), "GUN_GAME", "résumé après départ")
present[2] = nil
eq(P.summary(leaving, 63, 2, isPresent), nil, "résumé vide sans votant présent")

-- Expiry: a pending request dies after the fixed window and clears itself.
local stale = P.new()
eq(P.request(stale, 1, "GUN_GAME", 2, 0, "FFA").status, "VOTE", "vote à l'ouverture")
eq(stale.expiresAt, P.WINDOW, "fenêtre fixée au premier vote")
eq(P.request(stale, 2, "GUN_GAME", 2, P.WINDOW - 1, "FFA").status, "APPLY", "vote encore valide avant expiration")
eq(P.request(stale, 1, "GUN_GAME", 2, 200, "FFA").status, "VOTE", "nouveau vote après application")
eq(P.request(stale, 2, "GUN_GAME", 2, 200 + P.WINDOW, "FFA").status, "VOTE", "ancien vote expiré")
eq(P.summary(stale, 1000, 2), nil, "résumé expiré")
eq(next(stale.votes), nil, "votes expirés purgés")

-- A second request inside the window never extends the original deadline.
local window = P.new()
eq(P.request(window, 1, "GUN_GAME", 4, 100, "FFA").status, "VOTE", "premier vote fenêtré")
eq(window.expiresAt, 100 + P.WINDOW, "échéance initiale")
eq(P.request(window, 2, "GUN_GAME", 4, 130, "FFA").status, "VOTE", "second vote fenêtré")
eq(window.expiresAt, 100 + P.WINDOW, "échéance non prolongée")
eq(P.summary(window, 100 + P.WINDOW + 1, 4), nil, "fenêtre close")

-- Invalid requests never mutate the stored votes.
local guarded = P.new()
eq(P.request(guarded, 1, "GUN_GAME", 2, 10, "FFA").status, "VOTE", "vote initial")
eq(P.request(guarded, 0 / 0, "GUN_GAME", 2, 11, "FFA").status, "INVALID", "joueur NaN")
eq(P.request(guarded, 2, "DUEL", 2, 11, "FFA").status, "INVALID", "mode inconnu")
eq(P.request(guarded, 2, "GUN_GAME", 0, 11, "FFA").status, "INVALID", "votants invalides")
eq(P.request(guarded, 2, "GUN_GAME", 2, -1, "FFA").status, "INVALID", "horloge négative")
eq(P.request(guarded, 2, "GUN_GAME", 2, 0 / 0, "FFA").status, "INVALID", "horloge NaN")
eq(P.request(nil, 1, "GUN_GAME", 2, 11, "FFA").status, "INVALID", "état absent")
eq(P.request(guarded, 1.5, "GUN_GAME", 2, 11, "FFA").status, "INVALID", "joueur fractionnaire")
eq(P.summary(guarded, 12, 2), "GUN_GAME", "vote initial intact après refus")
eq(P.summary(nil, 12, 2), nil, "résumé sans état")
eq(P.summary(guarded, 0 / 0, 2), nil, "résumé sans horloge")

-- Invalid votes stored by an older version are dropped instead of counted.
local corrupt = P.new()
corrupt.votes[5] = { mode = "GUN_GAME", at = true }
corrupt.votes[6] = { mode = "DUEL", at = 100 }
corrupt.votes["bad"] = { mode = "GUN_GAME", at = 100 }
corrupt.expiresAt = 500
local repaired = P.request(corrupt, 1, "GUN_GAME", 4, 100, "FFA")
eq(repaired.status, "VOTE", "votes corrompus ignorés")
eq(repaired.count, 1, "seul le vote valide compte")
eq(repaired.needed, 3, "majorité sur quatre joueurs")
eq(corrupt.votes[5], nil, "vote corrompu supprimé")
eq(corrupt.votes[6], nil, "mode inconnu supprimé")
eq(corrupt.votes["bad"], nil, "clé invalide supprimée")

-- Long deterministic run: bounded memory and majority always respected.
local state = P.new()
local seed = 7
local function nextRandom(maximum)
    seed = (seed * 1103515245 + 12345) % 2147483648
    return math.floor(seed / 65536) % maximum + 1
end
local applications, refusals = 0, 0
local at = 1000
for _ = 1, 4000 do
    at += nextRandom(9)
    local userId = nextRandom(6)
    local mode = nextRandom(2) == 1 and "FFA" or "GUN_GAME"
    local voters = nextRandom(5) + 1
    local result = P.request(state, userId, mode, voters, at, "FFA")
    assert(result.status == "APPLY" or result.status == "VOTE" or result.status == "CURRENT", result.status)
    local stored = 0
    for _ in pairs(state.votes) do stored += 1 end
    assert(stored <= P.MAX_VOTERS, "votes stockés bornés")
    assert(stored <= 6, "au plus un vote par joueur simulé")
    if result.status == "VOTE" then
        assert(result.count < result.needed, "VOTE reste sous la majorité")
        assert(stored == result.count, "un seul mode en attente dans la simulation")
    end
    if result.status == "APPLY" then
        applications += 1
        eq(next(state.votes), nil, "application vide les votes")
    else
        refusals += 1
    end
    assert(result.count <= P.MAX_VOTERS, "compte borné")
end
assert(applications > 0 and refusals > 0, "simulation couvre application et attente")
while at < 100000 do
    at += 17
    if P.summary(state, at, 4) == nil then break end
end
eq(P.summary(state, at, 4), nil, "la simulation expire sans fuite")

print("IRON YARD mode request policy: OK")
