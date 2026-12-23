local Profile = require(script.Parent.OperatorProfile)
-- IRON YARD / server-authoritative, session-only combat awards.
-- Cosmetics and XP never determine weapon damage, wins or matchmaking.
-- Persistent grants go through the existing leased career service.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PrecisionNet = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PrecisionNet"))
local ProgressionService = require(script.Parent:WaitForChild("ProgressionService"))
local ProfileService = require(script.Parent:WaitForChild("ProfileService"))
local CombatAwards = {}
local killListener = nil

function CombatAwards.setKillListener(fn)
    killListener = type(fn) == "function" and fn or nil
end
local VictoryAwardPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VictoryAwardPolicy"))
local CombatMedalPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatMedalPolicy"))
local ScrapRewards = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScrapRewards"))
local states = {}
local started = false
local remotes
local firstBloodAwarded = false

local CHAIN_WINDOW_SECONDS = 7.0

local function stateFor(player)
    local state = states[player]
    if not state then
        state = {
            sessionXP = 0,
            roundXP = 0,
            roundScrap = 0,
            streak = 0,
            chain = 0,
            lastEliminationAt = -math.huge,
            victoryGranted = false,
        }
        states[player] = state
        player:SetAttribute("IronYardSessionXP", state.sessionXP)
        player:SetAttribute("IronYardRoundXP", state.roundXP)
        player:SetAttribute("IronYardRoundScrap", state.roundScrap)
        player:SetAttribute("IronYardKillStreak", state.streak)
    end
    return state
end

-- Credits SCRAP through the persistent profile and mirrors the round total
-- so the results card can show the reward without any client-side grant.
local function creditScrap(player, state, amount)
    state.roundScrap = (state.roundScrap or 0) + amount
    ProfileService.credit(player, amount)
    if player.Parent then player:SetAttribute("IronYardRoundScrap", state.roundScrap) end
end

function CombatAwards.recordElimination(player, headshot, weaponId)
    if not player or not player:IsA("Player") or not player.Parent then return end
    if Workspace:GetAttribute("NeonMatchPhase") ~= "LIVE" then return end
    local state = stateFor(player)
    local firstBlood = not firstBloodAwarded
    if firstBlood then firstBloodAwarded = true end
    local now = os.clock()
    if now - state.lastEliminationAt <= CHAIN_WINDOW_SECONDS then
        state.chain += 1
    else
        state.chain = 1
    end
    state.lastEliminationAt = now
    state.streak += 1
    Profile.add(player,"Best",state.streak)
    Profile.add(player,"weekKills")
    if weaponId then Profile.add(player,"Master"..weaponId) end
    -- Session-only XP balances regular eliminations, precision and multi-kills.
    local points = 100 + (headshot and 35 or 0)
        + math.min(75, (state.chain - 1) * 25)
        + (state.streak >= 5 and 20 or 0)
    state.roundXP += points
    state.sessionXP += points
    -- Grant only after server-verified damage has registered a real elimination.
    -- ProgressionService remains safe when DataStore is temporarily offline.
    local objectiveWeapon = Workspace:GetAttribute("IronYardMatchMode") == "FFA" and weaponId or nil
    local unlockedFinish = ProgressionService.recordElimination(player, points, headshot == true, objectiveWeapon)
    if unlockedFinish then player:SetAttribute("IronYardRoundFinishUnlocked", unlockedFinish) end
    creditScrap(player, state, ScrapRewards.Elimination)
    ProfileService.track(player, "elimination", 1)
    if headshot then ProfileService.track(player, "headshot", 1) end
    if killListener then killListener(player, weaponId) end
    player:SetAttribute("IronYardRoundXP", state.roundXP)
    player:SetAttribute("IronYardSessionXP", state.sessionXP)
    player:SetAttribute("IronYardKillStreak", state.streak)
    if remotes then
        remotes.WeaponFeedback:FireClient(player, {
            kind = "CombatAward",
            medal = CombatMedalPolicy.medal(state.chain, state.streak,
                headshot == true, firstBlood),
            points = points,
            roundXP = state.roundXP,
            sessionXP = state.sessionXP,
            streak = state.streak,
        })
    end
end

-- Distinct victory grant: the match service calls this exactly once for
-- the verified human winner. No bot or tied round ever sends this event.
function CombatAwards.recordVictory(player)
    if not player or not player:IsA("Player") or not player.Parent then return end
    if Workspace:GetAttribute("NeonMatchPhase") ~= "LIVE" then return end
    local state = stateFor(player)
    -- Only one award per player per round, even if an end callback is retried.
    -- Set the guard BEFORE invoking progression/persistence or client events.
    if not VictoryAwardPolicy.claim(state) then return end
    local bonus = 250
    state.roundXP += bonus
    state.sessionXP += bonus
    local unlockedFinish = ProgressionService.recordVictory(player)
    if unlockedFinish then player:SetAttribute("IronYardRoundFinishUnlocked", unlockedFinish) end
    creditScrap(player, state, ScrapRewards.Victory)
    player:SetAttribute("IronYardRoundXP", state.roundXP)
    player:SetAttribute("IronYardSessionXP", state.sessionXP)
    if remotes then
        remotes.WeaponFeedback:FireClient(player, {
            kind = "CombatAward",
            medal = "ROUND VICTORY",
            points = bonus,
            roundXP = state.roundXP,
            sessionXP = state.sessionXP,
            streak = state.streak,
        })
    end
end

function CombatAwards.recordFfaCompletion(player)
    ProgressionService.recordFfaCompletion(player)
    creditScrap(player, stateFor(player), ScrapRewards.Completion)
end

function CombatAwards.recordDeath(player)
    if Workspace:GetAttribute("NeonMatchPhase") == "LIVE" and (player:GetAttribute("IronYardRangeSession") or 0)%2 == 0 then Profile.add(player,"Deaths") end
    local state = states[player]
    if not state then return end
    state.streak = 0
    state.chain = 0
    state.lastEliminationAt = -math.huge
    if player.Parent then player:SetAttribute("IronYardKillStreak", 0) end
end

function CombatAwards.resetRound()
    firstBloodAwarded = false
    for player, state in pairs(states) do
        state.roundXP = 0
        state.roundScrap = 0
        VictoryAwardPolicy.reset(state)
        state.streak = 0
        state.chain = 0
        state.lastEliminationAt = -math.huge
        if player.Parent then
            player:SetAttribute("IronYardRoundXP", 0)
            player:SetAttribute("IronYardRoundScrap", 0)
            player:SetAttribute("IronYardKillStreak", 0)
            player:SetAttribute("IronYardRoundFinishUnlocked", nil)
        end
    end
end

function CombatAwards.start()
    if started then return end
    started = true
    remotes = PrecisionNet.getRemotes(true)
    Players.PlayerAdded:Connect(stateFor)
    Players.PlayerRemoving:Connect(function(player)
        states[player] = nil
    end)
    for _, player in ipairs(Players:GetPlayers()) do
        stateFor(player)
    end
end

return CombatAwards
