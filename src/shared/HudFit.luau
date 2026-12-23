-- Pure HUD fit math shared by the score panel, round results and podium.
local HudFit = {}

function HudFit.scorePanel(viewportWidth)
    return math.clamp((viewportWidth - 124) / 340, 0.6, 1)
end

function HudFit.results(viewportX, viewportY)
    return math.clamp(math.min(viewportX / 470, viewportY / 416), 0.54, 1)
end

function HudFit.podium(viewportX, viewportY)
    return math.clamp(math.min(viewportX / 760, viewportY / 470), 0.5, 1)
end

return HudFit
