#!/usr/bin/env python3
"""Drive the production input callbacks and render step with a Luau fixture."""
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
source = (root / "src/client/init.client.luau").read_text(encoding="utf-8")
gamepad = (root / "src/shared/GamepadCombatPolicy.luau").read_text(encoding="utf-8")


def section(start, end):
    first = source.index(start)
    return source[first:source.index(end, first)]


fixture = r"""
local function signal()
    local handlers = {}
    return {
        Connect = function(_, handler)
            local connection = {callback = handler, connected = true}
            table.insert(handlers, connection)
            return {Disconnect = function() connection.connected = false end}
        end,
        fire = function(_, ...)
            for _, handler in ipairs(handlers) do
                if handler.connected then handler.callback(...) end
            end
        end,
    }
end

local function enum()
    return setmetatable({}, {__index = function(self, name)
        local item = {Name = name}
        self[name] = item
        return item
    end})
end

local Enum = {KeyCode = enum(), UserInputType = enum(), RenderPriority = {Camera = {Value = 1}}}
Enum.UserInputState = enum()
local now = 0
local os = {clock = function() return now end}
local GuiService = {MenuIsOpen = false, MenuOpened = signal(), MenuClosed = signal()}
local UserInputService = {
    InputBegan = signal(), InputEnded = signal(), JumpRequest = signal(),
    WindowFocusReleased = signal(), GamepadDisconnected = signal(), TouchEnded = signal(),
    TouchEnabled = true,
}
local lastDevice = Enum.UserInputType.Touch
function UserInputService:GetLastInputType() return lastDevice end
local physicalSpace = false
function UserInputService:IsKeyDown() return physicalSpace end
function UserInputService:GetFocusedTextBox() return nil end

local duelOpen = false
local playerGui = {
    GetAttribute = function() return duelOpen end,
    DescendantAdded = signal(), DescendantRemoving = signal(),
    FindFirstChild = function() return nil end,
}
local phase = "LIVE"
local fireEpoch = 1
local rangeSession = 0
local player = {UserId = 1, GetAttribute = function(_, name)
    if name == "IronYardRangeSession" then return rangeSession end
end}
local workspace = {GetAttribute = function(_, name)
    return name == "IronYardFireEpoch" and fireEpoch or phase
end}
local aimUpdates = 0
local remotes = {
    WeaponFx = {OnClientEvent = signal()},
    WeaponFeedback = {OnClientEvent = signal()},
    SetAiming = {FireServer = function() aimUpdates += 1 end},
    SetSprinting = {FireServer = function() end},
}
local feedbackEpoch = 1
local latestAmmoEpoch = 1
local nativeTypeof = typeof
local function typeof(value)
    return type(value) == "table" and value.isVector and "Vector3" or nativeTypeof(value)
end
local nativeGui = {Name = "TouchGui", Parent = playerGui, Enabled = true,
    IsA = function(_, class) return class == "ScreenGui" end}
local nativeFrame = {Name = "TouchControlFrame", Parent = nativeGui, Visible = true,
    IsA = function(_, class) return class == "GuiObject" end}
local function newJumpButton()
    local properties = {AbsolutePosition = signal(), AbsoluteSize = signal()}
    return {Name = "JumpButton", Parent = nativeFrame, Visible = true, InputBegan = signal(),
        GetPropertyChangedSignal = function(_, name) return properties[name] end,
        IsA = function(_, class) return class == "GuiButton" end}
end
local hud = {
    open = false,
    updateCrosshair = function() end,
    updateReloadProgress = function() end,
    resetCombatFeedback = function() end,
    setScoped = function() end,
    setAmmo = function() end,
}
function hud:isSettingsOpen() return self.open end
function hud:toggleSettings() self.open = not self.open end

local currentWeaponId = "AssaultRifle"
local lastLocalFire = {}
local pendingReadyAt
local quickThrowReturn, resumeHeldAutomaticFire
local nextLocalGlobalFireAt = 0
local function restoreQuickThrow() end
local ShotResponseMetrics = {cancelPose = function() end, clearPending = function() end}
local ammoByWeapon = {}
local readyCues = 0
local combatFx = {}
local visuals = {
    playReadySound = function() readyCues += 1 end,
    playFireSound = function(_, weaponId) table.insert(combatFx, weaponId) end,
    resetCombatFx = function() table.insert(combatFx, "reset") end,
    setScoped = function() end,
    setSprinting = function() end,
    setReloading = function() end,
}
local weapon = {aimFov = 58}
local WeaponConfig = {get = function() return weapon end}
local AutomaticFireCadence = {waitSeconds = function() return 0.1 end, isAutomatic = function() return true end}
local queued = {}
local task = {spawn = function(fn) table.insert(queued, coroutine.create(fn)) end,
    wait = coroutine.yield, defer = function(fn) fn() end}
local function advanceFire()
    for i = #queued, 1, -1 do
        local thread = queued[i]
        local ok, result = coroutine.resume(thread)
        assert(ok, result)
        if coroutine.status(thread) == "dead" then table.remove(queued, i) end
    end
end

local shots, jumps, refreshes = 0, 0, 0
local scoped, sprinting, boosting = false, false, false
local localSlidingUntil = -math.huge
local cancelAimForMobility, updateTouchActions
local fireWeapon = function() shots += 1 end
local stopBoosting = function() boosting = false end
local startBoosting = function() boosting = true end
local requestJumpMovement = function() jumps += 1 end
local clearHeldCombatInput, releaseTouchFire
local updateTouchVisibility = function() refreshes += 1 end
local function noop() end
local applyCameraFov, applyLocalMoveSpeed = noop, noop
local applyMenuMouseState, showLocalBody, tryStartWallRun, updateLocalWallRun = noop, noop, noop, noop
local applyBoostThrust, applyAirControl, applyFallGravity, updateCameraFeel = noop, noop, noop, noop
local humanoid = {Health = 100, MoveDirection = {Magnitude = 0}}
local rootPart = {Anchored = false}
local grounded = false
local function getCharacterParts() return nil, humanoid, rootPart end
local function isGrounded() return grounded end
local MovementConfig = {boostFuelMax = 100, boostFuelRegenPerSecond = 76}
local localBoostFuel = 100
function hud:setBoostFuel() end
local render
local RunService = {BindToRenderStep = function(_, _, _, fn) render = fn end}

local function press(key, device, processed)
    UserInputService.InputBegan:fire({KeyCode = Enum.KeyCode[key], UserInputType = Enum.UserInputType[device]}, processed)
end
local function openMenu()
    GuiService.MenuIsOpen = true
    GuiService.MenuOpened:fire()
end
local function closeMenu()
    GuiService.MenuIsOpen = false
    GuiService.MenuClosed:fire()
end
"""

checks = r"""
press("Unknown", "MouseButton1")
press("ButtonL2", "Gamepad1")
press("ButtonL3", "Gamepad1")
physicalSpace = true
press("Space", "Keyboard", true)
advanceFire()
render(0.016)
assert(shots == 1 and sprinting and boosting)

openMenu()
advanceFire()
render(0.016)
assert(shots == 1 and not scoped and not sprinting and not boosting,
    "Opening Roblox menu must release a held trigger, sprint and boost")

press("ButtonA", "Gamepad1", true)
press("ButtonR2", "Gamepad1")
press("ButtonL2", "Gamepad1")
press("M", "Keyboard")
UserInputService.JumpRequest:fire()
assert(shots == 1 and jumps == 0 and not hud.open and not scoped and refreshes == 1)

closeMenu()
render(0.016)
advanceFire()
assert(not boosting and shots == 1 and refreshes == 2, "Closing menu must require fresh input")

press("ButtonR2", "Gamepad1")
press("ButtonL2", "Gamepad1")
assert(shots == 2 and scoped, "New trigger and aim inputs work after closing")

releaseTouchFire = function() touchFireHeld = false end
beginHeldFire(false, true)
assert(touchFireHeld)
UserInputService.WindowFocusReleased:fire()
advanceFire()
assert(not touchFireHeld and not scoped and shots == 2)
physicalSpace = false
press("Space", "Keyboard", true)
render(0.016)
assert(boosting, "Native processed jump still arms keyboard boost")
UserInputService.InputEnded:fire({KeyCode = Enum.KeyCode.Space, UserInputType = Enum.UserInputType.Keyboard})
render(0.016)
assert(not boosting)

duelOpen = true
UserInputService.JumpRequest:fire()
press("ButtonR2", "Gamepad1")
assert(shots == 2 and jumps == 0, "Duel lobby still blocks combat inputs")

duelOpen = false
local layoutChanges = 0
updateTouchLayout = function() layoutChanges += 1 end
local jump = newJumpButton()
playerGui.DescendantAdded:fire(jump)
jump:GetPropertyChangedSignal("AbsolutePosition"):fire()
jump:GetPropertyChangedSignal("AbsoluteSize"):fire()
assert(layoutChanges == 3, "Native button creation, movement and resize each refresh layout")
local function touchJump(button)
    local input = {UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin}
    button.InputBegan:fire(input)
    return input
end
local tap = touchJump(jump)
UserInputService.JumpRequest:fire()
now += 0.12
render(0.016)
UserInputService.TouchEnded:fire(tap)
assert(jumps == 1 and not boosting, "Brief touch still jumps without boosting")
local held = touchJump(jump)
local second = touchJump(jump)
grounded = true
now += 0.2
render(0.016)
assert(not boosting, "A hold cannot start boost before takeoff")
grounded = false
render(0.016)
UserInputService.TouchEnded:fire(second)
assert(boosting, "A separate finger cannot release the active jump hold")
UserInputService.TouchEnded:fire(held)
assert(not boosting, "The owning finger releases boost immediately")

local function holdJump(button)
    local input = touchJump(button)
    now += 0.2
    render(0.016)
    assert(boosting, "A fresh hold on an available native button boosts in air")
    return input
end

held = holdJump(jump)
held.UserInputState = Enum.UserInputState.Cancel
render(0.016)
assert(not boosting, "Cancelled touch releases boost before the next thrust")
holdJump(jump)
openMenu()
closeMenu()
render(0.016)
assert(not boosting, "Menu closure cannot resume an old held touch")
holdJump(jump)
lastDevice = Enum.UserInputType.Gamepad1
render(0.016)
lastDevice = Enum.UserInputType.Touch
render(0.016)
assert(not boosting, "Switching to controller releases the touch hold")
holdJump(jump)
phase = "DUEL_PREP"
render(0.016)
phase = "LIVE"
render(0.016)
assert(not boosting, "A new round cannot inherit a held touch from duel prep")
holdJump(jump)
humanoid = {Health = 100, MoveDirection = {Magnitude = 0}}
render(0.016)
assert(not boosting, "Replacing the character clears the old hold")
holdJump(jump)
playerGui.DescendantRemoving:fire(jump)
assert(not boosting, "Removing the native button releases its held input")
local changesAfterRemoval = layoutChanges
jump:GetPropertyChangedSignal("AbsoluteSize"):fire()
assert(layoutChanges == changesAfterRemoval, "A removed native button cannot refresh layout")
local replacement = newJumpButton()
playerGui.DescendantAdded:fire(replacement)
holdJump(replacement)
nativeGui.Enabled = false
render(0.016)
assert(not boosting, "Hiding the native touch GUI releases boost")
currentWeaponId = "Shotgun"
ammoByWeapon.Shotgun = { loaded = 1 }
pendingReadyAt = now + 0.08
render(0.016)
assert(readyCues == 0, "No cue while the B-8 is still cycling")
now += 0.08
render(0.016)
render(0.016)
assert(readyCues == 1, "An armed B-8 plays exactly one ready cue")
pendingReadyAt = now + 0.08
openMenu()
closeMenu()
now += 0.08
render(0.016)
assert(readyCues == 1, "Closing the menu must not replay a pending cue")
pendingReadyAt = now + 0.08
phase = "DUEL_BREAK"
now += 0.08
render(0.016)
phase = "LIVE"
render(0.016)
assert(readyCues == 1, "Cues due during the duel break must not carry into the next round")

local function incomingEffect(kind, epoch)
    local vector = {isVector = true, Magnitude = 1}
    remotes.WeaponFx.OnClientEvent:fire({
        kind = kind, epoch = epoch, shooterUserId = 2, weaponId = "Pistol",
        origin = vector, direction = vector, length = 10,
    })
end
phase = "DUEL_BREAK"
incomingEffect("PlayerTracer", 1)
incomingEffect("BotTracer", 1)
incomingEffect("FireSound", 1)
assert(#combatFx == 0, "Late world effects from the closing round must stay silent")
phase = "LIVE"
incomingEffect("PlayerTracer", 2)
assert(#combatFx == 2 and combatFx[1] == "reset" and combatFx[2] == "Pistol",
    "A new-epoch packet must reset the old effects before playing, even if replication lags")
fireEpoch = 2
incomingEffect("BotTracer", 1)
incomingEffect("FireSound", 1)
incomingEffect("PlayerTracer", 1)
assert(#combatFx == 2, "Effects from an old generation must not play in the new round")

clearHeldCombatInput()
local function release(key, device)
    UserInputService.InputEnded:fire({KeyCode = Enum.KeyCode[key], UserInputType = Enum.UserInputType[device]})
end
press("Unknown", "MouseButton2")
assert(scoped)
press("LeftShift", "Keyboard")
assert(not scoped)
localSlidingUntil = now + 0.3
release("LeftShift", "Keyboard")
render(0.016)
assert(not scoped, "Releasing sprint during a slide must wait for the slide to finish")
now += 0.31
render(0.016)
assert(scoped, "A continuously held mouse aim should resume after sprint/slide")
local updates = aimUpdates
render(0.016)
assert(aimUpdates == updates, "Holding aim after recovery sends no redundant server commands")

press("ButtonL2", "Gamepad1")
release("Unknown", "MouseButton2")
assert(scoped, "Releasing the mouse must preserve a still-held controller aim")
ammoByWeapon[currentWeaponId] = {reloading = true}
setScoped(false) -- The production Ammo handler releases ADS on confirmed reload.
render(0.016)
assert(not scoped)
ammoByWeapon[currentWeaponId].reloading = false
render(0.016)
assert(scoped, "A continuously held controller aim should resume after reload")
openMenu()
closeMenu()
render(0.016)
assert(not scoped, "Closing a menu cannot resume an old held aim")
phase = "DUEL_PREP"
press("Unknown", "MouseButton2")
phase = "LIVE"
render(0.016)
assert(not scoped, "An aim input from duel preparation must not carry into LIVE")
press("Unknown", "MouseButton2")
press("ButtonL2", "Gamepad1")
UserInputService.GamepadDisconnected:fire()
assert(scoped, "Disconnecting the controller must preserve active mouse aim")
release("Unknown", "MouseButton2")
assert(not scoped)
setScoped(true) -- Touch uses an explicit toggle, not a physical hold.
press("LeftShift", "Keyboard")
release("LeftShift", "Keyboard")
render(0.016)
assert(not scoped, "A touch toggle cancelled by sprint must stay off")
currentWeaponId = "AssaultRifle"
ammoByWeapon.AssaultRifle = {loaded = 0, reloading = true}
latestAmmoEpoch = 2
press("Unknown", "MouseButton1")
local beforeRefill = shots
local refill = {kind = "Ammo", weaponId = "AssaultRifle", loaded = 30, capacity = 30, reloading = false, epoch = 2}
remotes.WeaponFeedback.OnClientEvent:fire(refill)
assert(shots == beforeRefill + 1, "A server-confirmed refill immediately resumes held automatic fire")
remotes.WeaponFeedback.OnClientEvent:fire(refill)
assert(shots == beforeRefill + 1, "A duplicate refill may not restart held fire")
release("Unknown", "MouseButton1")
ammoByWeapon.Shotgun = {loaded = 0, reloading = false}
remotes.WeaponFeedback.OnClientEvent:fire({
    kind = "Ammo", weaponId = "AssaultRifle", loaded = 30, capacity = 30,
    reloading = false, epoch = 3,
})
assert(ammoByWeapon.AssaultRifle.loaded == 30 and ammoByWeapon.Shotgun == nil,
    "A newer epoch's first magazine must invalidate every previous-epoch weapon slot")
fireEpoch = 3
remotes.WeaponFeedback.OnClientEvent:fire({
    kind = "Ammo", weaponId = "Shotgun", loaded = 0, capacity = 6,
    reloading = false, epoch = 2,
})
assert(ammoByWeapon.Shotgun == nil, "A late magazine must not repopulate the old slot")
rangeSession = 1
ammoByWeapon.Shotgun = {loaded = 4, reloading = false}
pendingReadyAt = now + 0.4
local beforePracticeEpoch = #combatFx
remotes.WeaponFeedback.OnClientEvent:fire({
    kind = "Ammo", weaponId = "AssaultRifle", loaded = 21, capacity = 30,
    reloading = false, epoch = 4, rangeSession = 1,
})
assert(ammoByWeapon.Shotgun.loaded == 4 and pendingReadyAt == now + 0.4 and #combatFx == beforePracticeEpoch,
    "An unrelated FFA round must preserve practice magazines and effects")
print("IRON YARD input lifecycle: held aim recovery, device and menu resets, native jump and boost passed")
"""

guard = ""
if "local function combatInputBlocked()" in source:
    guard = section("local function combatInputBlocked()", "local function getCharacterParts()")
practice = (root / "src/shared/PracticeMode.luau").read_text(encoding="utf-8")
practice = practice.replace(
    'local WeaponConfig = if script then require(script.Parent:WaitForChild("WeaponConfig")) else require("./WeaponConfig")',
    "local WeaponConfig = DrillWeapons",
)
weapons = (root / "src/shared/WeaponConfig.luau").read_text(encoding="utf-8")
chunks = [
    fixture, "local DrillWeapons = (function()\n" + weapons + "\nend)()\n",
    "local PracticeMode = (function()\n" + practice + "\nend)()\n", "local GamepadCombatPolicy = (function()\n" + gamepad + "\nend)()\n", guard,
    "local WeaponAudioPolicy = (function()\n"
    + (root / "src/shared/WeaponAudioPolicy.luau").read_text(encoding="utf-8") + "\nend)()\n",
    "local FireEpochPolicy = (function()\n"
    + (root / "src/shared/FireEpochPolicy.luau").read_text(encoding="utf-8") + "\nend)()\n",
    "local WeaponAimReloadPolicy = (function()\n"
    + (root / "src/shared/WeaponAimReloadPolicy.luau").read_text(encoding="utf-8") + "\nend)()\n",
    "local WeaponReloadFinishPolicy = (function()\n"
    + (root / "src/shared/WeaponReloadFinishPolicy.luau").read_text(encoding="utf-8") + "\nend)()\n",
    section("local function setSprinting(", "local function requestSlide("),
    section("local function aimPhaseOpen(", "local function refreshTouchSelection("),
    section("local mouseFireHeld = false", "local function advanceFeedbackEpoch("),
    section("local function advanceFeedbackEpoch(", "remotes.WeaponFx.OnClientEvent:Connect"),
    section("remotes.WeaponFx.OnClientEvent:Connect", "remotes.MovementState.OnClientEvent:Connect"),
    section('RunService:BindToRenderStep("IronYardClientCameraFeel"', "\nenforceFirstPerson()"),
    section("-- Observe the native jump button", "-- IRON YARD / SAFE AREA"),
    checks,
]
with TemporaryDirectory() as directory:
    script = Path(directory) / "test-combat-input-lifecycle.luau"
    script.write_text("\n".join(chunks), encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(script)], check=True)
