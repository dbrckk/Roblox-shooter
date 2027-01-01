local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SurvivalPlan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SurvivalPlan"))
if SurvivalPlan.ENABLED then
	Players.CharacterAutoLoads = false
	workspace:SetAttribute("IronYardMatchMode","SURVIVAL")
end
require(script:WaitForChild("OperatorProfile")).start()
require(script:WaitForChild("ProfileService")).start()
-- Initialize DataStore sessions before XP-earning gameplay services.
local ProgressionService = require(script:WaitForChild("ProgressionService"))
ProgressionService.start()
local CombatAwards = require(script:WaitForChild("CombatAwards"))
CombatAwards.start()
local ScoreService = require(script:WaitForChild("ScoreService"))
if not SurvivalPlan.ENABLED then ScoreService.start() end
local MapService = require(script:WaitForChild("MapService"))
local MovementService = require(script:WaitForChild("MovementService"))
local WeaponService = require(script:WaitForChild("WeaponService"))

MapService.start()
local SupplyService = require(script:WaitForChild("SupplyService"))
SupplyService.start()
local WeaponAssetLoader = require(script:WaitForChild("WeaponAssetLoader"))
WeaponAssetLoader.start()
local VanguardAssetLoader = require(script:WaitForChild("VanguardAssetLoader"))
VanguardAssetLoader.start()
local SpawnService = require(script:WaitForChild("SpawnService"))
if not SurvivalPlan.ENABLED then SpawnService.start() end
MovementService.start()
WeaponService.start()
if SurvivalPlan.ENABLED then
    require(script:WaitForChild("SurvivalFittedArt")).apply()
    local Lighting = game:GetService("Lighting")
    Lighting.ClockTime = 18.1
    Lighting.Brightness = 1.65
    require(script:WaitForChild("SurvivalFixtures")).apply()
    require(script:WaitForChild("SurvivalService")).start()
    return
end
local BotPerfService = require(script:WaitForChild("BotPerfService"))
BotPerfService.start()
local DuelRoom = require(script:WaitForChild("DuelRoom"))
local BotService = require(script:WaitForChild("BotService"))
if not DuelRoom.isDedicated then BotService.start() end
local MatchService = require(script:WaitForChild("MatchService"))
MatchService.start()
require(script.Ranked).start()
DuelRoom.startExchange(require(game.ReplicatedStorage.Shared.QueueExchange))
