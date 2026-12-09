-- IRON YARD: short local elimination camera.
-- Uses only the server-observed attacker snapshot on the victim character.
-- No combat, respawn, score or remote authority is touched.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PracticeMode = require(Shared:WaitForChild("PracticeMode"))
local KillcamPolicy = require(Shared:WaitForChild("KillcamPolicy"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local active = false
local token = 0
local bound = false
local savedCameraType = nil
local savedCFrame = nil
local startedAt = 0
local shotVictim = nil
local shotAttacker = nil

local function toTable(value)
    if typeof(value) ~= "Vector3" then return nil end
    return { x = value.X, y = value.Y, z = value.Z }
end

local function toVector(value)
    return Vector3.new(value.x, value.y, value.z)
end

local function stop(restore)
    token += 1
    if bound then
        RunService:UnbindFromRenderStep("IronYardKillcam")
        bound = false
    end
    active = false
    if restore and savedCameraType then
        local camera = Workspace.CurrentCamera
        if camera then camera.CameraType = savedCameraType end
    end
    savedCameraType = nil
    savedCFrame = nil
end

local renderKillcam
renderKillcam = function()
    if not active then return end
    local camera = Workspace.CurrentCamera
    if not camera or not savedCFrame then
        stop(true)
        return
    end
    local progress = (os.clock() - startedAt) / KillcamPolicy.DURATION
    if progress >= 1 then
        stop(true)
        return
    end
    local shot = KillcamPolicy.shot(shotVictim, shotAttacker)
    if not shot then
        stop(true)
        return
    end
    local alpha = KillcamPolicy.blend(progress, GuiService.ReducedMotionEnabled)
    local target = CFrame.lookAt(toVector(shot.position), toVector(shot.look))
    camera.CFrame = savedCFrame:Lerp(target, alpha)
end

local function start(victimPosition, attackerPosition)
    stop(true)
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local shot = KillcamPolicy.shot(toTable(victimPosition), toTable(attackerPosition))
    if not shot then return end
    token += 1
    local current = token
    active = true
    savedCameraType = camera.CameraType
    savedCFrame = camera.CFrame
    startedAt = os.clock()
    shotVictim = toTable(victimPosition)
    shotAttacker = toTable(attackerPosition)
    camera.CameraType = Enum.CameraType.Scriptable
    RunService:BindToRenderStep("IronYardKillcam",
        Enum.RenderPriority.Camera.Value + 1, renderKillcam)
    bound = true
    task.delay(KillcamPolicy.DURATION, function()
        if current == token then stop(true) end
    end)
end

local trackedCharacter = nil
local deathConnection = nil

local function untrack()
    if deathConnection then
        deathConnection:Disconnect()
        deathConnection = nil
    end
    trackedCharacter = nil
end

local function onDeath()
    local character = trackedCharacter
    if not character or character ~= player.Character then return end
    task.delay(0.14, function()
        if character ~= player.Character or character.Parent == nil then return end
        local head = character:FindFirstChild("Head")
            or character:FindFirstChild("HumanoidRootPart")
        local attacker = character:GetAttribute("IronYardDefeatPosition")
        if not head or typeof(attacker) ~= "Vector3" then return end
        local phase = Workspace:GetAttribute("NeonMatchPhase")
        local state = {
            dead = true,
            phase = phase,
            spectating = playerGui:GetAttribute("IronYardSpectating") == true,
            practice = PracticeMode.active(player),
            victim = toTable(head.Position),
            attacker = toTable(attacker),
        }
        if not KillcamPolicy.shouldPlay(state) then return end
        start(head.Position, attacker)
    end)
end

local function track(character)
    untrack()
    if not character then return end
    trackedCharacter = character
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        humanoid = character:WaitForChild("Humanoid", 5)
    end
    if not humanoid then return end
    if humanoid.Health <= 0 then
        onDeath()
    else
        deathConnection = humanoid.Died:Connect(onDeath)
    end
end

local characterAdded = player.CharacterAdded:Connect(function(character)
    stop(true)
    track(character)
end)

local phaseConnection = Workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(function()
    if Workspace:GetAttribute("NeonMatchPhase") ~= "LIVE" then stop(true) end
end)
local spectateConnection =
    playerGui:GetAttributeChangedSignal("IronYardSpectating"):Connect(function()
        if playerGui:GetAttribute("IronYardSpectating") == true then stop(true) end
    end)
local practiceConnection = player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(function()
    if PracticeMode.active(player) then stop(true) end
end)

track(player.Character)

script.Destroying:Connect(function()
    stop(false)
    characterAdded:Disconnect()
    phaseConnection:Disconnect()
    spectateConnection:Disconnect()
    practiceConnection:Disconnect()
    untrack()
end)
