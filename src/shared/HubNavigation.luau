-- IRON YARD / pure back-target map for keyboard and gamepad hub navigation.
local HubNavigation = {}
local BACK = {
    home = nil,
    base = "home",
    shop = "base",
    collection = "base",
    contracts = "base",
    pass = "base",
    cases = "base",
    leaderboard = "base",
    mastery = "base",
    career = "base",
    history = "base",
    weekly = "base",
    arsenal = "base",
    compare = "arsenal",
    controls = "base",
    editor = "collection",
    preview = "collection",
    training = "base",
    league = "base",
    vote = nil,
}

function HubNavigation.backTarget(page)
    if type(page) ~= "string" then return nil end
    return BACK[page]
end

return HubNavigation
