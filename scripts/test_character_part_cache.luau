-- Character part cache: stable characters are never rescanned per frame.
local Cache = require("../src/shared/CharacterPartCache")

local function eq(actual, expected, description)
    assert(actual == expected, description .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end

local calls = { humanoid = 0, root = 0 }
local function resolver(name)
    return function(character)
        calls[name] += 1
        return character[name]
    end
end

local state = Cache.new()
eq(state.character, nil, "new cache is empty")
eq(state.humanoid, nil, "new cache has no humanoid")
eq(state.root, nil, "new cache has no root")

local charA = { name = "A" }
local humA, rootA = { name = "HumA" }, { name = "RootA" }
humA.Parent, rootA.Parent = charA, charA
charA.humanoid, charA.root = humA, rootA

-- 1 000 frame lookups on the same live character resolve only once.
for _ = 1, 1000 do
    local humanoid, root = Cache.resolve(state, charA, resolver("humanoid"), resolver("root"))
    eq(humanoid, humA, "cached humanoid returned")
    eq(root, rootA, "cached root returned")
end
eq(calls.humanoid, 1, "humanoid resolved once for a stable character")
eq(calls.root, 1, "root resolved once for a stable character")

-- A detached child triggers only that child's lookup.
rootA.Parent = nil
local replacementRoot = { name = "RootA2", Parent = charA }
charA.root = replacementRoot
local humanoid, root = Cache.resolve(state, charA, resolver("humanoid"), resolver("root"))
eq(humanoid, humA, "humanoid stays cached")
eq(root, replacementRoot, "replacement root is found")
eq(calls.humanoid, 1, "humanoid lookup not repeated on root replacement")
eq(calls.root, 2, "root lookup refreshed once")

-- Detached humanoid triggers only the humanoid lookup.
humA.Parent = nil
local replacementHumanoid = { name = "HumA2", Parent = charA }
charA.humanoid = replacementHumanoid
humanoid, root = Cache.resolve(state, charA, resolver("humanoid"), resolver("root"))
eq(humanoid, replacementHumanoid, "replacement humanoid is found")
eq(root, replacementRoot, "root stays cached")
eq(calls.humanoid, 2, "humanoid lookup refreshed once")
eq(calls.root, 2, "root lookup not repeated on humanoid replacement")

-- A new character refreshes both parts once.
local charB = { name = "B" }
local humB, rootB = { name = "HumB" }, { name = "RootB" }
humB.Parent, rootB.Parent = charB, charB
charB.humanoid, charB.root = humB, rootB
humanoid, root = Cache.resolve(state, charB, resolver("humanoid"), resolver("root"))
eq(humanoid, humB, "new character humanoid")
eq(root, rootB, "new character root")
eq(calls.humanoid, 3, "humanoid resolved for new character")
eq(calls.root, 3, "root resolved for new character")

-- Nil character clears the cache; returning to the same character re-resolves.
eq(Cache.resolve(state, nil, resolver("humanoid"), resolver("root")), nil,
    "nil character clears cache")
eq(state.humanoid, nil, "humanoid cleared with nil character")
humanoid, root = Cache.resolve(state, charB, resolver("humanoid"), resolver("root"))
eq(humanoid, humB, "cached parts restored after respawn")
eq(calls.humanoid, 4, "nil character invalidates cached humanoid")

-- Missing spawn parts retry until available, then cache.
local charC = { name = "C" }
local spawnCalls = { humanoid = 0, root = 0 }
local function spawnResolver(name)
    return function(character)
        spawnCalls[name] += 1
        return character[name]
    end
end
local h, r = Cache.resolve(state, charC, spawnResolver("humanoid"), spawnResolver("root"))
eq(h, nil, "missing humanoid returns nil")
eq(r, nil, "missing root returns nil")
eq(spawnCalls.humanoid, 1, "missing humanoid retried")
local humC, rootC = { Parent = charC }, { Parent = charC }
charC.humanoid, charC.root = humC, rootC
h, r = Cache.resolve(state, charC, spawnResolver("humanoid"), spawnResolver("root"))
eq(h, humC, "late humanoid found")
eq(r, rootC, "late root found")
eq(spawnCalls.humanoid, 2, "late humanoid resolved once more")
eq(spawnCalls.root, 2, "late root resolved once more")
for _ = 1, 500 do
    Cache.resolve(state, charC, spawnResolver("humanoid"), spawnResolver("root"))
end
eq(spawnCalls.humanoid, 2, "once present, humanoid stays cached")
eq(spawnCalls.root, 2, "once present, root stays cached")

-- Invalid states and callbacks fail safely.
eq(Cache.resolve(nil, charC, resolver("humanoid"), resolver("root")), nil,
    "nil state rejected")
eq(Cache.reset(nil), false, "nil reset rejected")
local invalid = Cache.new()
h, r = Cache.resolve(invalid, charC, "not a function", nil)
eq(h, nil, "invalid humanoid resolver rejected")
eq(r, nil, "missing root resolver rejected")
eq(invalid.character, charC, "character identity still recorded")
eq(Cache.reset(invalid), true, "reset succeeds")
eq(invalid.character, nil, "reset clears character")

print("IRON YARD character part cache: OK")
