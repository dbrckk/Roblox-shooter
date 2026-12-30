-- IRON YARD / cached humanoid and root lookups for hot client paths.
-- Pure Lua: resolvers are injected by the caller, so tests can prove the
-- cache never re-scans a stable character on every rendered frame.
local Cache = {}

function Cache.new()
    return { character = nil, humanoid = nil, root = nil }
end

function Cache.reset(state)
    if type(state) ~= "table" then return false end
    state.character = nil
    state.humanoid = nil
    state.root = nil
    return true
end

local function attached(value, owner)
    return value ~= nil and value.Parent == owner
end

-- Resolve the current character's Humanoid and HumanoidRootPart through the
-- supplied callbacks only when the character changed or a cached child left
-- its parent. A missing child is retried on the next call (spawn frames).
function Cache.resolve(state, character, findHumanoid, findRoot)
    if type(state) ~= "table" then return nil, nil end
    if character == nil then
        state.character = nil
        state.humanoid = nil
        state.root = nil
        return nil, nil
    end
    local sameCharacter = state.character == character
    local humanoid = sameCharacter and state.humanoid or nil
    if not attached(humanoid, character) then
        humanoid = type(findHumanoid) == "function" and findHumanoid(character) or nil
        state.humanoid = humanoid
    end
    local root = sameCharacter and state.root or nil
    if not attached(root, character) then
        root = type(findRoot) == "function" and findRoot(character) or nil
        state.root = root
    end
    state.character = character
    return humanoid, root
end

return Cache
