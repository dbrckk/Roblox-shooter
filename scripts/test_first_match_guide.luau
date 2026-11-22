local Guide = require("../src/shared/FirstMatchGuide")
assert(Guide.objective(15) == "FIRST TO 15 ELIMINATIONS")
assert(Guide.objective(20) == "FIRST TO 20 ELIMINATIONS")
assert(Guide.objective(nil) == "FIRST TO 15 ELIMINATIONS")
assert(Guide.objective(0) == "FIRST TO 1 ELIMINATIONS")
assert(Guide.objective(999) == "FIRST TO 100 ELIMINATIONS")

local completed, shown = {}, {}
assert(Guide.nextAction(completed, shown) == "FIRE")
shown.FIRE = true
assert(Guide.nextAction(completed, shown) == "RELOAD", "The fire cue cannot hide later controls")
assert(Guide.nextAction({}, { FIRE = true, RELOAD = true }) == "DUEL",
    "A player can find duels without firing first")
assert(Guide.nextAction({}, { FIRE = true, RELOAD = true, DUEL = true }) == nil,
    "Idle players are shown each cue once")
completed.FIRE = true
assert(Guide.nextAction(completed, shown) == "RELOAD")
assert(Guide.nextAction({ FIRE = true, RELOAD = true }, {}) == "DUEL",
    "Skip reload guidance when the server already confirmed it")
shown.RELOAD = true
assert(Guide.nextAction(completed, shown) == "DUEL", "Duel is discoverable without mandatory reload")
completed.DUEL = true
assert(Guide.nextAction(completed, shown) == nil, "Opening the duel menu completes its guidance")

local left, since = Guide.clock(60, nil, true, 100)
assert(left == 60 and since == 100)
left, since = Guide.clock(left, since, false, 103)
assert(left == 57 and since == nil, "Joining near the end of a match leaves briefing time for the next match")
left, since = Guide.clock(left, since, true, 120)
assert(left == 57 and since == 120, "Intermission or menus must not consume live briefing time")
left, since = Guide.clock(left, since, false, 180)
assert(left == 0 and since == nil)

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
