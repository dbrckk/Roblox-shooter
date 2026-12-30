-- IRON YARD / gamepad haptic feedback (client-only, cosmetic).
-- No remote, no server write, no gameplay read: the same events that already
-- drive the HUD and audio drive the motors, after server confirmation for hits.
-- Haptics are skipped when no gamepad is the active device, when a motor is
-- unsupported, when the Roblox/system menu is open and when the player asked
-- for reduced motion.
local GuiService = game:GetService("GuiService")
local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Policy = require(Shared:WaitForChild("ControllerHapticsPolicy"))
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))

local player = Players.LocalPlayer

local MOTORS = {
    Small = Enum.VibrationMotor.Small,
    Large = Enum.VibrationMotor.Large,
}

local Haptics = {}
local lastAt = {}
local tokens = {}
local running = {}

-- Only the gamepad that actually produced the last input may vibrate: a
-- plugged-in pad must stay silent while the player uses mouse/keyboard.
local function activePad()
    local ok, pads = pcall(function()
        return UserInputService:GetConnectedGamepads()
    end)
    if not ok or type(pads) ~= "table" or #pads == 0 then return nil end
    local last = UserInputService:GetLastInputType()
    for _, pad in ipairs(pads) do
        if pad == last then return pad end
    end
    return nil
end

local function motorSupported(pad, motorName)
    local motor = MOTORS[motorName]
    if not motor then return false end
    local ok, supported = pcall(function()
        return HapticService:IsMotorSupported(pad, motor)
    end)
    return ok and supported == true
end

local function setMotor(pad, motorName, value)
    local motor = MOTORS[motorName]
    if not motor then return false end
    local ok = pcall(function()
        HapticService:SetMotor(pad, motor, value)
    end)
    return ok
end

-- Release every motor immediately: respawn, menu, round end or limitation.
function Haptics.stopAll()
    for motorName, entry in pairs(running) do
        tokens[motorName] = (tokens[motorName] or 0) + 1
        setMotor(entry.pad, motorName, 0)
        running[motorName] = nil
    end
end

function Haptics.pulse(name)
    local spec = Policy.spec(name)
    if not spec then return false end
    local pad = activePad()
    local options = {
        reducedMotion = GuiService.ReducedMotionEnabled == true,
        menuOpen = GuiService.MenuIsOpen == true,
        gamepad = pad ~= nil,
        supported = pad ~= nil and motorSupported(pad, spec.motor),
    }
    local now = os.clock()
    local pulse = Policy.pulse(name, now, lastAt[name], options)
    if not pulse then return false end
    if not setMotor(pad, pulse.motor, pulse.amplitude) then return false end
    lastAt[name] = now
    local token = (tokens[pulse.motor] or 0) + 1
    tokens[pulse.motor] = token
    running[pulse.motor] = { pad = pad }
    task.delay(pulse.duration, function()
        -- A newer pulse on the same motor owns the release.
        if tokens[pulse.motor] ~= token then return end
        local entry = running[pulse.motor]
        if entry then
            setMotor(entry.pad, pulse.motor, 0)
            running[pulse.motor] = nil
        end
    end)
    return true
end

function Haptics.fire(weaponId)
    local event = Policy.fireEvent(weaponId)
    if not event then return false end
    return Haptics.pulse(event)
end

function Haptics.hit(headshot, killed)
    return Haptics.pulse(Policy.hitEvent(headshot, killed))
end

local function phaseAllowsFeedback()
    return Workspace:GetAttribute("NeonMatchPhase") == "LIVE" or PracticeMode.active(player)
end

-- Confirmed damage is stamped by the server on the victim character, exactly
-- like the incoming-fire indicator; no extra remote is introduced.
local hitConnection = nil
local boundCharacter = nil

local function releaseCharacter()
    if hitConnection then
        hitConnection:Disconnect()
        hitConnection = nil
    end
    boundCharacter = nil
end

local function bindCharacter(character)
    releaseCharacter()
    if not character or character ~= player.Character then return end
    boundCharacter = character
    hitConnection = character:GetAttributeChangedSignal("IronYardLastHitTime"):Connect(function()
        if boundCharacter ~= character or player.Character ~= character then return end
        if not phaseAllowsFeedback() then return end
        Haptics.pulse("Damaged")
    end)
end

player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(character)
    if boundCharacter == character then
        releaseCharacter()
        Haptics.stopAll()
    end
end)
if player.Character then bindCharacter(player.Character) end

Workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(function()
    if not phaseAllowsFeedback() then Haptics.stopAll() end
end)

GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
    if GuiService.ReducedMotionEnabled then Haptics.stopAll() end
end)

return Haptics
