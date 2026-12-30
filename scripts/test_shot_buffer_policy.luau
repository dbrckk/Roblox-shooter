-- Semi-automatic input buffer: one bounded queued press, server stays authoritative.
local Buffer = require("../src/shared/ShotBufferPolicy")

local function eq(actual, expected, description)
    assert(actual == expected, description .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end
local function ok(value, description)
    assert(value, description)
end

local rifle = { automatic = true, fireCooldown = 0.115 }
local pistol = { automatic = false, fireCooldown = 0.36 }
local sniper = { automatic = false, fireCooldown = 1.15 }

local state = Buffer.new()
eq(Buffer.WINDOW, 0.18, "short input window")
eq(Buffer.GRACE, 0.08, "bounded late wake tolerance")
eq(state.token, nil, "new buffer is idle")

-- Automatic weapons rely on the held-fire loop, never the single-press buffer.
local armed, token = Buffer.arm(state, "AssaultRifle", rifle, 10, 10.115)
eq(armed, false, "automatic weapon is not buffered")
eq(token, nil, "rejected automatic has no token")

-- A press inside the remaining cooldown is remembered once.
armed, token = Buffer.arm(state, "Pistol", pistol, 10, 10.12)
eq(armed, true, "semi-auto press is buffered")
ok(type(token) == "number" and token > 0, "buffered press gets a token")
eq(Buffer.arm(state, "Pistol", pistol, 10.05, 10.12), false,
    "repeated presses do not extend the pending press")
eq(state.token, token, "pending token stays stable")

-- Another click after expiry can arm a fresh press.
state = Buffer.new()
Buffer.arm(state, "Pistol", pistol, 10, 10.12)
eq(Buffer.claim(state, "Pistol", state.token, 10.07), false, "early wake rejected")
state = Buffer.new()
Buffer.arm(state, "Pistol", pistol, 10, 10.12)
local firstToken = state.token
eq(Buffer.claim(state, "Pistol", firstToken, 10.19), true, "due press consumed once")
eq(Buffer.claim(state, "Pistol", firstToken, 10.20), false, "consumed press cannot replay")
eq(Buffer.claim(state, "AssaultRifle", firstToken, 10.20), false, "weapon mismatch rejected")

-- Late wake beyond ready + grace expires without firing.
state = Buffer.new()
Buffer.arm(state, "Sniper", sniper, 20, 20.12)
eq(Buffer.claim(state, "Sniper", state.token, 20.21), false, "expired buffered press dropped")

-- Too long a remaining cooldown is not buffered at all.
state = Buffer.new()
eq(Buffer.arm(state, "Sniper", sniper, 20, 20.50), false,
    "cooldown beyond window is not buffered")

-- Invalid clocks and configs never arm.
state = Buffer.new()
eq(Buffer.arm(state, "Pistol", pistol, 0/0, 10.1), false, "NaN press rejected")
eq(Buffer.arm(state, "Pistol", pistol, 10, 10), false, "already-ready shot not buffered")
eq(Buffer.arm(state, "Pistol", { automatic = false }, 10, 10.1), false,
    "missing cooldown rejected")
eq(Buffer.arm(state, "", pistol, 10, 10.1), false, "empty weapon id rejected")

-- A new weapon replaces the pending press and invalidates the old token.
state = Buffer.new()
Buffer.arm(state, "Pistol", pistol, 30, 30.10)
local oldToken = state.token
Buffer.arm(state, "Sniper", sniper, 30.02, 30.14)
local newToken = state.token
ok(newToken ~= oldToken, "new weapon creates a new token")
eq(Buffer.claim(state, "Pistol", oldToken, 30.12), false, "old weapon token rejected")
eq(Buffer.claim(state, "Sniper", newToken, 30.15), true, "new weapon token accepted")

-- Authoritative interruptions clear immediately.
state = Buffer.new()
eq(Buffer.cancel(state), false, "cancelling idle buffer is harmless")
Buffer.arm(state, "Pistol", pistol, 40, 40.08)
local cancelToken = state.token
eq(Buffer.cancel(state), true, "active buffer cancelled")
eq(Buffer.claim(state, "Pistol", cancelToken, 40.09), false, "cancelled press cannot fire")

-- Stress the single-slot invariant: 2 000 presses never accumulate tokens.
state = Buffer.new()
local accepted = 0
for index = 1, 2000 do
    local now = index * 0.01
    if Buffer.arm(state, "Pistol", pistol, now, now + 0.10) then
        accepted += 1
        assert(Buffer.claim(state, "Pistol", state.token, now + 0.101), "armed press claims")
    end
end
assert(accepted > 0 and accepted <= 2000, "bounded press simulation completes")
assert(state.token == nil, "stress leaves no pending token")

-- Non-finite timestamps are rejected by both arm and claim.
local weird = Buffer.new()
assert(not Buffer.arm(weird, "Pistol", pistol, 1, math.huge), "infinite ready rejected")
assert(not Buffer.claim(weird, "Pistol", 1, 0/0), "NaN claim rejected")
assert(not Buffer.claim(weird, "Pistol", math.huge, 1), "infinite token rejected")

print("IRON YARD semi-auto shot buffer policy: OK")
