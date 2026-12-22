local Guide = require("../src/shared/FirstMatchGuide")
assert(Guide.objective(15) == "FIRST TO 15 ELIMINATIONS")
assert(Guide.objective(20) == "FIRST TO 20 ELIMINATIONS")
assert(Guide.objective(nil) == "FIRST TO 15 ELIMINATIONS")
assert(Guide.objective(0) == "FIRST TO 1 ELIMINATIONS")
assert(Guide.objective(999) == "FIRST TO 100 ELIMINATIONS")

local completed, shown = {}, {}
assert(Guide.nextAction(completed, shown) == "FIRE")
shown.FIRE = true
assert(Guide.nextAction(completed, shown) == nil, "Idle players are shown each cue once")
completed.FIRE = true
assert(Guide.nextAction(completed, shown) == "RELOAD")
assert(Guide.nextAction({ FIRE = true, RELOAD = true }, {}) == "DUEL",
    "Skip reload guidance when the server already confirmed it")
shown.RELOAD = true
assert(Guide.nextAction(completed, shown) == "DUEL", "Duel is discoverable without mandatory reload")
completed.DUEL = true
assert(Guide.nextAction(completed, shown) == nil, "Opening the duel menu completes its guidance")

local expected = {
    keyboard = { FIRE = "LEFT CLICK TO FIRE", RELOAD = "PRESS R", DUEL = "PRESS V FOR DUELS" },
    touch = { FIRE = "TAP FIRE TO SHOOT", RELOAD = "TAP RLD", DUEL = "TAP DUELS" },
    gamepad = { FIRE = "PRESS RT TO FIRE", RELOAD = "PRESS X", DUEL = "PRESS R3 FOR DUELS" },
}
for device, actions in pairs(expected) do
    for action, binding in pairs(actions) do
        local heading, control = Guide.prompt(action, device)
        assert(type(heading) == "string" and #heading > 0)
        assert(control == binding, device .. " " .. action .. " must show its actual binding")
    end
end
print("IRON YARD first-match guidance: objective, progression and three device bindings passed")
shown.DUEL = true
assert(Guide.nextAction(completed, shown) == "SLIDE")
completed.SLIDE = true
assert(Guide.nextAction(completed, shown) == nil)
completed.SLIDE = false
shown.SLIDE = true
assert(Guide.nextAction(completed, shown) == nil)
for device, binding in pairs({keyboard="HOLD SHIFT + PRESS C", touch="TAP RUN, THEN SLIDE", gamepad="HOLD L3 + PRESS B"}) do
    local _, control = Guide.prompt("SLIDE", device)
    assert(control == binding)
end

local Language=require("../src/shared/MatchLanguage")
local player={LocaleId="fr-fr",GetAttribute=function(self,key) return self[key] end}
local function translate(key) return Language.text(player,key) end
assert(Guide.objective(20,translate)=="OBJECTIF · 20 ÉLIMINATIONS")
for device in pairs(expected) do
    for _,action in ipairs({"FIRE","RELOAD","DUEL","SLIDE"}) do
        local heading,control=Guide.prompt(action,device)
        assert(translate(heading)~=heading and translate(control)~=control)
    end
end
player.KitLanguage="EN"
assert(Guide.objective(20,translate)==Guide.objective(20))
