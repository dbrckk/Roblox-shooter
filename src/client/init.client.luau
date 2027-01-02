local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(shared:WaitForChild("OperatorKit"))
local SurvivalPlan = require(shared:WaitForChild("SurvivalPlan"))
local SurvivalRackOffer = require(shared:WaitForChild("SurvivalRackOffer"))
local SurvivalRackGuide = require(shared:WaitForChild("SurvivalRackGuide"))
local MovementConfig = require(shared:WaitForChild("MovementConfig"))
local WeaponConfig = require(shared:WaitForChild("WeaponConfig"))
local WeaponAimReloadPolicy = require(shared:WaitForChild("WeaponAimReloadPolicy"))
local WeaponSpreadPolicy = require(shared:WaitForChild("WeaponSpreadPolicy"))
local ScopeFovPolicy = require(shared:WaitForChild("ScopeFovPolicy"))
local CombatVfxProfile = require(shared:WaitForChild("CombatVfxProfile"))
local RemoteCombatFxBudget = require(shared:WaitForChild("RemoteCombatFxBudget"))
local remoteFxState = RemoteCombatFxBudget.new()
local TouchLayout = require(shared:WaitForChild("TouchLayout"))
local TouchAimPolicy = require(shared:WaitForChild("TouchAimPolicy"))
local GamepadCombatPolicy = require(shared:WaitForChild("GamepadCombatPolicy"))
local AutomaticFireCadence = require(shared:WaitForChild("AutomaticFireCadence"))
local ShotBufferPolicy = require(shared:WaitForChild("ShotBufferPolicy"))
local AutoReloadPolicy = require(shared:WaitForChild("AutoReloadPolicy"))
local CharacterPartCache = require(shared:WaitForChild("CharacterPartCache"))
local FireEpochPolicy = require(shared:WaitForChild("FireEpochPolicy"))
local FirstPersonBodyCache = require(shared:WaitForChild("FirstPersonBodyCache"))
local PrecisionNet = require(shared:WaitForChild("PrecisionNet"))
local HudController = require(script:WaitForChild("HudController"))
local WeaponVisuals = require(script:WaitForChild("WeaponVisuals"))
local MovementAudio = require(script:WaitForChild("MovementAudio"))
local FootstepDust = require(script:WaitForChild("FootstepDust"))
local ControllerHaptics = require(script:WaitForChild("ControllerHaptics"))

local remotes = PrecisionNet.getRemotes(false)
local currentWeaponId = "AssaultRifle"
local scoped = false
local sprinting = false
local localBoostFuel = MovementConfig.boostFuelMax
local baseFieldOfView = 70
local mouseSensitivity = 1
local lastLocalFire = {}
local nextLocalGlobalFireAt = 0
local pendingShot = ShotBufferPolicy.new()
local bufferedShotCall = false
local autoReload = AutoReloadPolicy.new()
local characterPartsCache = CharacterPartCache.new()
local shotRaycastParams = RaycastParams.new()
shotRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
shotRaycastParams.IgnoreWater = true
local shotRaycastIgnore = {}
local movementRaycastParams = RaycastParams.new()
movementRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
movementRaycastParams.IgnoreWater = true
local movementRaycastIgnore = {}
local ammoByWeapon = {}
local latestAmmoEpoch = 0
local observedFireEpoch = 0
local feedbackEpoch = 0
local touchWeaponButtons = {}
local releaseTouchFire = nil
local updateTouchActions = nil
local applyTouchDrag = nil
local updateTouchVisibility = nil
local cancelAimForMobility = nil
local clearHeldCombatInput = nil
local lastReloadRequestAt = -math.huge
local lastLocalSlideAt = -math.huge
local lastLocalSlideJumpAt = -math.huge
local lastLocalBoostAt = -math.huge
local lastLocalWallRunRequestAt = -math.huge
local lastLocalWallRunUpdateAt = -math.huge
local lastLocalMantleAt = -math.huge
local lastJumpActionAt = -math.huge
local lastGroundedAt = os.clock()
local lastBoostUpdateAt = -math.huge
local localSlidingUntil = -math.huge
local localBoosting = false
local localBoostStartedAt = -math.huge
local localWallRunning = false
local localWallSide = nil
local localWallNormal = nil
local localWallDirection = nil
local localWallRunStartedAt = -math.huge
local localWallRunStartVerticalSpeed = 0
local localWallRunSpeed = 0
local cameraRoll = 0
local hud = nil

local UP = Vector3.new(0, 1, 0)
local STANDING_CAMERA_OFFSET = Vector3.new(0, -0.05, -0.45)
local SLIDING_CAMERA_OFFSET = Vector3.new(0, -0.55, -0.52)
local LANDING_CAMERA_SECONDS = 0.22
local cameraMotion = {
    humanoid = nil,
    stanceOffset = STANDING_CAMERA_OFFSET,
    descentSpeed = 0,
    landingDepth = 0,
    landingAge = LANDING_CAMERA_SECONDS,
}

local existingGui = playerGui:FindFirstChild("PrecisionHud")
if existingGui then
	existingGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "PrecisionHud"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function getCamera()
	return workspace.CurrentCamera
end

local function applyMouseSensitivity()
	pcall(function()
		UserInputService.MouseDeltaSensitivity = mouseSensitivity * (scoped and Kit.read(player,"ADS") or 1)
	end)
end

local function applyCameraFov()
    local camera = getCamera()
    if not camera then return end
    -- Roblox may replace CurrentCamera during respawn / cutscenes while ADS.
    -- Reapply the current weapon's scope FOV, not only the hip-fire default.
    local config = WeaponConfig.get(currentWeaponId)
    local target = ScopeFovPolicy.fieldOfView(baseFieldOfView, scoped, config)
    if camera.FieldOfView ~= target then
        camera.FieldOfView = target
    end
end

local function applyMenuMouseState(isOpen)
    if GuiService.MenuIsOpen then return end
    local needsPointer = isOpen
        or playerGui:GetAttribute("IronYardDuelMenuOpen") == true
        or playerGui:GetAttribute("IronYardHub") == true
        or playerGui:GetAttribute("TZSurvivalWatching") == true
        or (workspace:GetAttribute("IronYardDedicatedDuel")
            and workspace:GetAttribute("NeonMatchPhase") ~= "LIVE")
    if playerGui:GetAttribute("IronYardSpectating") then
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMaxZoomDistance = 9
        player.CameraMinZoomDistance = 9
    else
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 0.5
    end
    if needsPointer then
		player.CameraMode = Enum.CameraMode.Classic
		UserInputService.MouseIconEnabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	elseif not playerGui:GetAttribute("IronYardSpectating") then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		UserInputService.MouseIconEnabled = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
end

local PracticeMode = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PracticeMode"))

hud = HudController.new(player, gui, WeaponConfig, {
	baseFov = baseFieldOfView,
	mouseSensitivity = mouseSensitivity,
	onFovChanged = function(fov)
		baseFieldOfView = fov
		applyCameraFov()
	end,
	onMouseSensitivityChanged = function(sensitivity)
		mouseSensitivity = sensitivity
		applyMouseSensitivity()
	end,
	onSettingsOpenChanged = function(isOpen)
        if isOpen and clearHeldCombatInput then clearHeldCombatInput() end
		applyMenuMouseState(isOpen)
        if updateTouchVisibility then updateTouchVisibility() end
	end,
    onPracticeRequested = function()
        remotes.SetPracticeRange:FireServer(not PracticeMode.active(player), PracticeMode.session(player))
    end,
    onPracticeStatsReset = function(session, revision)
        remotes.ResetPracticeStats:FireServer(session, revision)
    end,
    onPracticeDrillStart = function(session, previousId, mode)
        remotes.StartPracticeDrill:FireServer(session, previousId, mode)
    end,
    onPracticeDrillSelect = function(session, mode)
        remotes.SelectPracticeDrill:FireServer(session, mode)
    end,
    onPracticeRecordsRequested = function(session)
        remotes.LoadPracticeRecords:FireServer(session)
    end,
    onCareerFinishChanged = function(preference)
        remotes.SetCareerFinish:FireServer(preference)
    end,
})

local visuals = WeaponVisuals.new(WeaponConfig)
local movementAudio = MovementAudio.new()
-- The local dust layer consumes the audio contact cadence (no second loop).
movementAudio.contactListener = FootstepDust.emit

local function enforceFirstPerson()
	player.CameraMinZoomDistance = 0.5
	player.CameraMaxZoomDistance = 0.5
	applyMenuMouseState(hud and hud:isSettingsOpen() or false)
	applyMouseSensitivity()
	applyCameraFov()
end

local function combatInputBlocked()
    return GuiService.MenuIsOpen or hud:isSettingsOpen()
        or playerGui:GetAttribute("IronYardDuelMenuOpen") == true
        or playerGui:GetAttribute("IronYardHub") == true
        or playerGui:GetAttribute("IronYardSpectating") == true
end

local function findCharacterHumanoid(character)
	return character:FindFirstChildOfClass("Humanoid")
end

local function findCharacterRoot(character)
	return character:FindFirstChild("HumanoidRootPart")
end

local function getCharacterParts()
	local character = player.Character
	local humanoid, root = CharacterPartCache.resolve(characterPartsCache,
		character, findCharacterHumanoid, findCharacterRoot)
	return character, humanoid, root
end

local function isGrounded(humanoid)
	return humanoid and humanoid.FloorMaterial ~= Enum.Material.Air
end

local function getFlatCameraVectors()
	local camera = getCamera()
	if not camera then
		return Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
	end

	local forward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	local right = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)

	if forward.Magnitude < 0.05 then
		forward = Vector3.new(0, 0, -1)
	else
		forward = forward.Unit
	end

	if right.Magnitude < 0.05 then
		right = Vector3.new(1, 0, 0)
	else
		right = right.Unit
	end

	return forward, right
end

local function getInputMoveDirection()
	local forward, right = getFlatCameraVectors()
	local direction = Vector3.new(0, 0, 0)

	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		direction += forward
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		direction -= forward
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		direction += right
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		direction -= right
	end

	if direction.Magnitude < 0.05 then
        -- Roblox's native thumbstick and touch joystick already drive
        -- Humanoid.MoveDirection. Use that server-observable movement for
        -- boost, airborne steering and wallruns without a second joystick
        -- implementation or any client-controlled speed multiplier.
        local _, humanoid = getCharacterParts()
        local native = humanoid and humanoid.MoveDirection
        if native and native.Magnitude >= 0.15 then
            local planar = Vector3.new(native.X, 0, native.Z)
            if planar.Magnitude >= 0.15 then return planar.Unit end
        end
		return nil
	end

	return direction.Unit
end

local function getMoveDirection()
	local inputDirection = getInputMoveDirection()
	if inputDirection then
		return inputDirection
	end

	local forward = getFlatCameraVectors()
	return forward
end

local function makeMovementRaycastParams(character)
	-- Reused every wallrun/mantle probe: no RaycastParams or filter table
	-- allocation on the movement hot path. Both entries are rewritten first.
	movementRaycastIgnore[1] = character
	movementRaycastIgnore[2] = workspace.CurrentCamera
	movementRaycastParams.FilterDescendantsInstances = movementRaycastIgnore
	return movementRaycastParams
end

local function isWallRunnable(part)
	return part and part:GetAttribute("WallRunnable") == true
end

local function isMantleTarget(part)
	return part and (part:GetAttribute("MantleTarget") == true or part:GetAttribute("WallRunnable") == true)
end

local function applyLocalMoveSpeed()
	local _, humanoid = getCharacterParts()
	if not humanoid then
		return
	end

	if localWallRunning then
		humanoid.WalkSpeed = localWallRunSpeed > 0 and localWallRunSpeed or MovementConfig.wallRunSpeed
	elseif os.clock() < localSlidingUntil then
		humanoid.WalkSpeed = MovementConfig.slideSpeed
	else
		humanoid.WalkSpeed = sprinting and MovementConfig.sprintSpeed or MovementConfig.walkSpeed
	end
end

-- Cache parts when the character streams in. Roblox's camera transparency
-- controller can overwrite LocalTransparencyModifier each render frame, so
-- only the cached parts (not GetDescendants) are reconciled after camera updates.
local visibleRig = nil
local visibleRigConnections = {}
local visibleRigParts = FirstPersonBodyCache.new()

local function addFirstPersonPart(part)
    if not part:IsA("BasePart") or not visibleRig
        or not part:IsDescendantOf(visibleRig) then return end
    local name = string.lower(part.Name)
    local isArm = string.find(name, "arm") ~= nil or string.find(name, "hand") ~= nil
    local hide = part.Name == "Head" or part.Name == "Head Visual"
        or part.Name == "HumanoidRootPart" or isArm
        or part:FindFirstAncestorWhichIsA("Accessory") ~= nil
    FirstPersonBodyCache.add(visibleRigParts, part, hide and 1 or 0)
end

local function trackFirstPersonItem(item)
    if item:IsA("BasePart") then
        addFirstPersonPart(item)
    elseif item:IsA("Accessory") or item:IsA("Model") or item:IsA("Folder") then
        -- Roblox may add a pre-populated Accessory/Model in one operation.
        -- DescendantAdded may also fire for its children: add is idempotent.
        for _, descendant in ipairs(item:GetDescendants()) do
            addFirstPersonPart(descendant)
        end
    end
end

local function untrackFirstPersonItem(item)
    if item:IsA("BasePart") then
        FirstPersonBodyCache.remove(visibleRigParts, item)
    elseif item:IsA("Accessory") or item:IsA("Model") or item:IsA("Folder") then
        -- A whole streamed accessory can leave at once. Only scan that
        -- departing subtree, never the entire character each frame.
        for _, descendant in ipairs(item:GetDescendants()) do
            if descendant:IsA("BasePart") then
                FirstPersonBodyCache.remove(visibleRigParts, descendant)
            end
        end
    end
end

local function ensureBodyVisibility(character)
    if visibleRig == character then return end
    for _, connection in ipairs(visibleRigConnections) do
        connection:Disconnect()
    end
    table.clear(visibleRigConnections)
    visibleRig = character
    FirstPersonBodyCache.clear(visibleRigParts)
    if not character then return end
    -- Only whole-character traversal: initial registration on respawn.
    for _, part in ipairs(character:GetDescendants()) do
        addFirstPersonPart(part)
    end
    table.insert(visibleRigConnections,
        character.DescendantAdded:Connect(trackFirstPersonItem))
    table.insert(visibleRigConnections,
        character.DescendantRemoving:Connect(untrackFirstPersonItem))
end

local function showLocalBody()
    local character, humanoid = getCharacterParts()
    ensureBodyVisibility(character)
    if not humanoid then return end

    for _, entry in ipairs(visibleRigParts.list) do
        local part = entry.part
        if part:IsDescendantOf(character)
            and part.LocalTransparencyModifier ~= entry.transparency then
            part.LocalTransparencyModifier = entry.transparency
        end
    end
end

local function setSprinting(enabled)
    if enabled and cancelAimForMobility then
        cancelAimForMobility()
    end
	if sprinting == enabled then
		return
	end

	sprinting = enabled
    if updateTouchActions then updateTouchActions() end
	applyLocalMoveSpeed()
	visuals:setSprinting(sprinting)
	remotes.SetSprinting:FireServer(sprinting)
end

local function requestSlide()
	local _, humanoid, root = getCharacterParts()
	local now = os.clock()
	if localWallRunning or not sprinting or not humanoid or not root or not isGrounded(humanoid) or now - lastLocalSlideAt < MovementConfig.slideCooldown then
		return
	end

	local direction = getMoveDirection()
	lastLocalSlideAt = now
	localSlidingUntil = now + MovementConfig.slideDuration
	root.AssemblyLinearVelocity = Vector3.new(
		direction.X * MovementConfig.slideSpeed,
		math.max(root.AssemblyLinearVelocity.Y, MovementConfig.slideHop),
		direction.Z * MovementConfig.slideSpeed
	)
	humanoid.WalkSpeed = MovementConfig.slideSpeed

	task.delay(MovementConfig.slideDuration, function()
		applyLocalMoveSpeed()
	end)

	remotes.MovementAction:FireServer({
		action = "Slide",
		direction = direction,
	})
end

local function requestSlideJump()
	local _, humanoid, root = getCharacterParts()
	local now = os.clock()
	local canSlideJump = MovementConfig.canSlideJump(now < localSlidingUntil, lastLocalSlideAt, now)
	if not humanoid or not root or not canSlideJump or now - lastLocalSlideJumpAt < MovementConfig.slideJumpCooldown then
		return false
	end

	local direction = getMoveDirection()
	lastLocalSlideJumpAt = now
	localSlidingUntil = -math.huge
	root.AssemblyLinearVelocity = Vector3.new(
		direction.X * MovementConfig.slideJumpForwardSpeed,
		MovementConfig.slideJumpUpSpeed,
		direction.Z * MovementConfig.slideJumpForwardSpeed
	)
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	applyLocalMoveSpeed()

	remotes.MovementAction:FireServer({
		action = "SlideJump",
		direction = direction,
	})

	return true
end

local function startBoosting()
	local _, humanoid, root = getCharacterParts()
	local now = os.clock()
	if not humanoid or not root or isGrounded(humanoid) or localWallRunning or localBoostFuel < MovementConfig.boostFuelMinToStart or now - lastGroundedAt < MovementConfig.boostStartDelay or now - lastLocalBoostAt < MovementConfig.boostCooldown then
		return false
	end

	if localBoosting then
		return true
	end

	localBoosting = true
	localBoostStartedAt = now
	lastLocalBoostAt = now
	lastBoostUpdateAt = now

	local direction = getInputMoveDirection()
	hud:setBoostFuel(localBoostFuel / MovementConfig.boostFuelMax)

	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

	remotes.MovementAction:FireServer({
		action = "BoostStart",
		direction = direction,
	})

	return true
end

local function stopBoosting()
	if not localBoosting then
		return
	end

	localBoosting = false
	localBoostStartedAt = -math.huge
	remotes.MovementAction:FireServer({
		action = "BoostStop",
	})
end

local function lerpNumber(a, b, alpha)
	return a + (b - a) * alpha
end

local function getBoostThrottle()
	local heldTime = math.max(0, os.clock() - localBoostStartedAt)
	local ramp = math.clamp(heldTime / MovementConfig.boostFeatherRampTime, 0, 1)
	local throttle = lerpNumber(MovementConfig.boostFeatherMinThrottle, 1, ramp)
	return throttle, ramp
end

local function moveVectorToward(current, target, maxDelta)
	local offset = target - current
	local distance = offset.Magnitude
	if distance <= maxDelta or distance < 0.001 then
		return target
	end

	return current + offset.Unit * maxDelta
end

local function getAirControlSpeed(currentSpeed)
	if currentSpeed > MovementConfig.airControlMaxSpeed then
		return currentSpeed
	end

	return math.clamp(currentSpeed, MovementConfig.airControlBaseSpeed, MovementConfig.airControlMaxSpeed)
end

local function getBoostGravityAssist()
	return workspace.Gravity * math.max(0, 1 - MovementConfig.boostGravityMultiplier)
end

local function getWallHit(side)
	local character, _, root = getCharacterParts()
	if not character or not root then
		return nil
	end

	local sideDirection = root.CFrame.RightVector
	if side == "Left" then
		sideDirection = -sideDirection
	end

	return workspace:Raycast(root.Position, sideDirection * MovementConfig.wallRunRayDistance, makeMovementRaycastParams(character))
end

local function getWallDirection(normal, desiredDirection)
	local alongWall = normal:Cross(UP)
	if alongWall.Magnitude < 0.05 then
		return desiredDirection
	end

	alongWall = Vector3.new(alongWall.X, 0, alongWall.Z).Unit
	if alongWall:Dot(desiredDirection) < 0 then
		alongWall = -alongWall
	end

	return alongWall
end

local function isWallRunDirectionValid(normal, desiredDirection, wallDirection)
	if not desiredDirection or desiredDirection.Magnitude < 0.05 then
		return false
	end

	if desiredDirection:Dot(wallDirection) < MovementConfig.wallRunMinInputDot then
		return false
	end

	return desiredDirection:Dot(normal) <= MovementConfig.wallRunTurnAwayDot
end

local function getWallRunStartInfo(root, hit, desiredDirection)
	if not desiredDirection or desiredDirection.Magnitude < 0.05 then
		return nil
	end

	local flatVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
	local speed = flatVelocity.Magnitude
	if speed < MovementConfig.wallRunMinSpeed then
		return nil
	end

	local velocityDirection = flatVelocity.Unit
	local wallDirection = getWallDirection(hit.Normal, desiredDirection)
	local approachDot = velocityDirection:Dot(-hit.Normal)
	local alongDot = math.abs(velocityDirection:Dot(wallDirection))
	if approachDot < MovementConfig.wallRunMinApproachDot or approachDot > MovementConfig.wallRunMaxApproachDot then
		return nil
	end
	if alongDot < MovementConfig.wallRunMinAlongDot or not isWallRunDirectionValid(hit.Normal, desiredDirection, wallDirection) then
		return nil
	end

	return wallDirection, speed
end

local function getWallRunVerticalSpeed(startedAt, startVerticalSpeed, now)
	local dropTime = math.max(0.001, MovementConfig.wallRunDuration - MovementConfig.wallRunDropDelay)
	local dropAlpha = math.clamp((now - startedAt - MovementConfig.wallRunDropDelay) / dropTime, 0, 1)
	return lerpNumber(startVerticalSpeed, MovementConfig.wallRunEndVerticalSpeed, dropAlpha)
end

local function getWallRunStartVerticalSpeed(root)
	return math.clamp(
		root.AssemblyLinearVelocity.Y,
		MovementConfig.wallRunEndVerticalSpeed,
		MovementConfig.wallRunStartVerticalSpeed
	)
end

local function stopLocalWallRun(shouldTellServer)
	if not localWallRunning then
		return
	end

	localWallRunning = false
	localWallSide = nil
	localWallNormal = nil
	localWallDirection = nil
	localWallRunStartedAt = -math.huge
	localWallRunStartVerticalSpeed = 0
	localWallRunSpeed = 0
	applyLocalMoveSpeed()

	if shouldTellServer then
		remotes.MovementAction:FireServer({
			action = "StopWallRun",
		})
	end
end

local function tryStartWallRun()
	local _, humanoid, root = getCharacterParts()
	local now = os.clock()
	if not humanoid or not root or localWallRunning or isGrounded(humanoid) or now - lastLocalWallRunRequestAt < 0.12 then
		return
	end

	local desiredDirection = getInputMoveDirection()
	if not desiredDirection then
		return
	end

	for _, side in ipairs({ "Left", "Right" }) do
		local hit = getWallHit(side)
		if hit and isWallRunnable(hit.Instance) then
			local wallDirection, entrySpeed = getWallRunStartInfo(root, hit, desiredDirection)
			if wallDirection then
				local runSpeed = math.clamp(entrySpeed, MovementConfig.wallRunSpeed, MovementConfig.wallRunMaxSpeed)
				local startVerticalSpeed = getWallRunStartVerticalSpeed(root)
				lastLocalWallRunRequestAt = now
				lastLocalWallRunUpdateAt = now
				localWallRunning = true
				localWallSide = side
				localWallNormal = hit.Normal
				localWallDirection = wallDirection
				localWallRunStartedAt = now
				localWallRunStartVerticalSpeed = startVerticalSpeed
				localWallRunSpeed = runSpeed
				localSlidingUntil = -math.huge
				root.AssemblyLinearVelocity = wallDirection * runSpeed - hit.Normal * MovementConfig.wallRunStickForce + UP * startVerticalSpeed
				applyLocalMoveSpeed()

				remotes.MovementAction:FireServer({
					action = "StartWallRun",
					side = side,
					direction = desiredDirection,
				})
				return
			end
		end
	end
end

local function updateLocalWallRun()
	local _, humanoid, root = getCharacterParts()
	if not localWallRunning or not humanoid or not root then
		return
	end

	local now = os.clock()
	local hit = getWallHit(localWallSide)
	if isGrounded(humanoid) or now - localWallRunStartedAt > MovementConfig.wallRunDuration or not hit or not isWallRunnable(hit.Instance) then
		stopLocalWallRun(true)
		return
	end

	local desiredDirection = getInputMoveDirection()
	if not desiredDirection then
		stopLocalWallRun(true)
		return
	end

	local wallDirection = getWallDirection(hit.Normal, desiredDirection)
	if not isWallRunDirectionValid(hit.Normal, desiredDirection, wallDirection) then
		stopLocalWallRun(true)
		return
	end

	localWallNormal = hit.Normal
	localWallDirection = wallDirection
	local verticalSpeed = getWallRunVerticalSpeed(localWallRunStartedAt, localWallRunStartVerticalSpeed, now)
	local runSpeed = localWallRunSpeed > 0 and localWallRunSpeed or MovementConfig.wallRunSpeed
	root.AssemblyLinearVelocity = localWallDirection * runSpeed - hit.Normal * MovementConfig.wallRunStickForce + UP * verticalSpeed

	if now - lastLocalWallRunUpdateAt > 0.08 then
		lastLocalWallRunUpdateAt = now
		remotes.MovementAction:FireServer({
			action = "WallRunUpdate",
			direction = desiredDirection,
		})
	end
end

local function requestWallJump()
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root or not localWallRunning or not localWallNormal or not localWallDirection then
		return false
	end

	local wallNormal = localWallNormal
	local wallDirection = localWallDirection
	local flatVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
	local carrySpeed = math.clamp(
		math.max(MovementConfig.wallJumpForwardSpeed, flatVelocity:Dot(wallDirection)),
		MovementConfig.wallJumpForwardSpeed,
		MovementConfig.wallRunMaxSpeed
	)
	stopLocalWallRun(false)
	root.AssemblyLinearVelocity =
		wallNormal * MovementConfig.wallJumpOutSpeed
		+ wallDirection * carrySpeed
		+ UP * MovementConfig.wallJumpUpSpeed
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

	remotes.MovementAction:FireServer({
		action = "WallJump",
	})

	return true
end

local function requestMantle()
	local character, humanoid, root = getCharacterParts()
	local now = os.clock()
	if not character or not humanoid or not root or now - lastLocalMantleAt < MovementConfig.mantleCooldown then
		return false
	end

	local direction = getMoveDirection()
	local origin = root.Position + UP * 0.4
	local hit = workspace:Raycast(origin, direction * MovementConfig.mantleDistance, makeMovementRaycastParams(character))
	if not hit or not isMantleTarget(hit.Instance) then
		return false
	end

	local part = hit.Instance
	local topY = part.Position.Y + part.Size.Y * 0.5
	local footY = root.Position.Y - 3
	local ledgeHeight = topY - footY
	if ledgeHeight < MovementConfig.mantleMinHeight or ledgeHeight > MovementConfig.mantleMaxHeight then
		return false
	end

	lastLocalMantleAt = now
	stopLocalWallRun(false)
	localSlidingUntil = -math.huge
	root.AssemblyLinearVelocity = direction * MovementConfig.mantleForwardSpeed + UP * MovementConfig.mantleUpSpeed

	task.delay(0.14, function()
		local _, currentHumanoid, currentRoot = getCharacterParts()
		if not currentHumanoid or not currentRoot then
			return
		end

		local targetPosition = Vector3.new(currentRoot.Position.X, topY + 3, currentRoot.Position.Z) + direction * 2.2
		currentRoot.CFrame = CFrame.lookAt(targetPosition, targetPosition + direction)
		currentRoot.AssemblyLinearVelocity = direction * MovementConfig.mantleForwardSpeed
		currentHumanoid:ChangeState(Enum.HumanoidStateType.Running)
	end)

	remotes.MovementAction:FireServer({
		action = "Mantle",
		direction = direction,
	})

	return true
end

local function requestJumpMovement()
	local now = os.clock()
	if now - lastJumpActionAt < 0.05 then
		return
	end

	lastJumpActionAt = now
	if requestWallJump() then
		return
	end
	if requestSlideJump() then
		return
	end
	if requestMantle() then
		return
	end
end

local function setScoped(enabled)
    local config = WeaponConfig.get(currentWeaponId)
    if enabled and (sprinting or not config
        or (not config.aimFov and not config.zoomFieldOfView)
        or not WeaponAimReloadPolicy.canEnterAim(ammoByWeapon[currentWeaponId])) then
        enabled = false
    end
    -- Scope state is independent of camera lifetime; a missing camera may
    -- not leave the HUD or viewmodel in a stale aim state.
    if enabled == scoped then
        applyCameraFov()
        return
    end
    scoped = enabled
    applyMouseSensitivity()
    if updateTouchActions then updateTouchActions() end
    applyCameraFov()
    hud:setScoped(scoped)
    visuals:setScoped(scoped)
    remotes.SetAiming:FireServer(scoped, PracticeMode.session(player))
end

cancelAimForMobility = function()
    if scoped then setScoped(false) end
end

local function refreshTouchSelection()
    hud:_updateLoadoutActive(currentWeaponId)
    for id, button in pairs(touchWeaponButtons) do
        if button.Parent then
            local mapped = Kit.slot(player,id)
            local selected = mapped == currentWeaponId
            local captions = {AssaultRifle="AR", Pistol="P", Shotgun="SG", Sniper="S", Knife="K",
                VectorSMG="VX", Revolver="H40", Marksman="DR"}
            button.Text = captions[mapped]
            button.BackgroundColor3 = selected and Color3.fromRGB(106, 117, 90)
                or Color3.fromRGB(38, 45, 43)
            local outline = button:FindFirstChildOfClass("UIStroke")
            if outline then
                outline.Color = selected and Color3.fromRGB(245, 216, 157)
                    or Color3.fromRGB(155, 145, 123)
            end
        end
    end
end

local function equipWeapon(weaponId, fromServer, slotInput)
    if slotInput and not SurvivalPlan.ENABLED and not PracticeMode.lockedDrillWeapon(player) then
        weaponId = Kit.slot(player,weaponId)
    end
	if not WeaponConfig.get(weaponId) then
		return
	end
    if SurvivalPlan.ENABLED then
        local attribute = SurvivalPlan.kitAttribute(weaponId)
        if not SurvivalPlan.kitAvailable(weaponId,attribute and player:GetAttribute(attribute)) then
            local offer = SurvivalRackOffer.get(weaponId,false,player:GetAttribute("IYSurvivalPoints"))
            if offer then
                local fr=string.sub(string.lower(player.LocaleId),1,2)=="fr"
                local name=SurvivalRackOffer.name(weaponId)
                local text=offer.missing>0 and SurvivalRackOffer.caption(offer,fr)
                    or (fr and "%s au casier · %d pts" or "%s at rack · %d pts"):format(name,offer.cost)
                playerGui:SetAttribute("IYSurvivalKitHint",text)
                playerGui:SetAttribute("IYSurvivalKitHintUntil",os.clock()+2.8)
                local character=player.Character
                local human=character and character:FindFirstChildOfClass("Humanoid")
                local stage=workspace:GetAttribute("IYSurvivalStage")
                if not fromServer and slotInput and not combatInputBlocked() and human and human.Health>0
                    and player:GetAttribute("IYSurvivalMember")==true and not character:GetAttribute("IYSurvivalDowned")
                    and (stage=="PREPARE" or stage=="WAVE") then
                    gui:SetAttribute(SurvivalRackGuide.ATTRIBUTE,SurvivalRackGuide.encode(weaponId,workspace:GetServerTimeNow()))
                end
            end
            return
        end
    end
    local lockedWeapon = PracticeMode.lockedDrillWeapon(player)
    if lockedWeapon and lockedWeapon ~= weaponId then return end
    local forcedWeapon = player:GetAttribute("IronYardForcedWeapon")
    if type(forcedWeapon) == "string" and forcedWeapon ~= weaponId then return end
    -- A buffered single-shot press never follows a weapon swap.
    ShotBufferPolicy.cancel(pendingShot)

    -- Release old FOV and scope HUD BEFORE changing the selected weapon.
    -- Pistol ADS -> sniper previously inherited the old gun's magnification.
    if currentWeaponId ~= weaponId and scoped then
        setScoped(false)
    end
	currentWeaponId = weaponId
    refreshTouchSelection()

	hud:setWeapon(weaponId)
    local ammunition = ammoByWeapon[weaponId]
    if ammunition then
        hud:setAmmo(weaponId, ammunition.loaded, ammunition.capacity,
            ammunition.reloading, ammunition.reloadEndsAt)
    end
	visuals:setWeapon(weaponId)
    if ammunition then
        visuals:setReloading(weaponId, ammunition.reloading,
            ammunition.loaded, ammunition.capacity, ammunition.reloadEndsAt)
    end
    if not fromServer then remotes.EquipWeapon:FireServer(weaponId, PracticeMode.session(player)) end
end

local function syncDrillWeapon()
    local weaponId = PracticeMode.lockedDrillWeapon(player)
    if weaponId and currentWeaponId ~= weaponId then equipWeapon(weaponId, true) end
end
player:GetAttributeChangedSignal(PracticeMode.DRILL_ATTRIBUTE):Connect(syncDrillWeapon)

local function syncForcedWeapon()
    local forced = player:GetAttribute("IronYardForcedWeapon")
    if type(forced) == "string" and WeaponConfig.get(forced) and currentWeaponId ~= forced then
        equipWeapon(forced, false)
    end
end
player:GetAttributeChangedSignal("IronYardForcedWeapon"):Connect(syncForcedWeapon)

local function getAimRay()
	local camera = getCamera()
	if not camera then
		return nil
	end

	local viewportSize = camera.ViewportSize
	return camera:ViewportPointToRay(viewportSize.X * 0.5, viewportSize.Y * 0.5)
end

local function requestReload()
    local config = WeaponConfig.get(currentWeaponId)
    if not config or not config.magazineSize then return end
    -- Starting a reload abandons any queued shot instead of firing after it.
    ShotBufferPolicy.cancel(pendingShot)
    local now = os.clock()
    if now - lastReloadRequestAt < 0.24 then return end
    local state = ammoByWeapon[currentWeaponId]
    if state and state.reloading then return end
    lastReloadRequestAt = now
    remotes.ReloadWeapon:FireServer(currentWeaponId, PracticeMode.session(player))
end

local function fireWeapon(weaponId)
    if combatInputBlocked() then return end
    local practice = PracticeMode.active(player)
    local drill = practice and PracticeMode.drill(player)
    if drill and (workspace:GetServerTimeNow() < drill.startsAt
        or not PracticeMode.permitsWeapon(drill, weaponId)) then return end
	local config = WeaponConfig.get(weaponId)
	if not config then
		return
	end

    local ammo = ammoByWeapon[weaponId]
    if ammo and (ammo.reloading or ammo.loaded <= 0 and ammo.capacity > 0) then
        if ammo.loaded <= 0 and not ammo.reloading then requestReload() end
        return
    end
    local _, humanoid = getCharacterParts()
    if not humanoid or humanoid.Health <= 0 then return end
    if workspace:GetAttribute("NeonMatchPhase") ~= "LIVE" and not practice then return end
    local fireEpoch = workspace:GetAttribute("IronYardFireEpoch")
    -- An unreplicated round generation cannot initiate a predicted shot.
    -- The actual server uses this snapshot to reject late round packets.
    if not FireEpochPolicy.valid(fireEpoch) or fireEpoch <= 0 then return end
    if workspace:GetAttribute("IronYardMatchMode") == "DUEL" then
        local a = workspace:GetAttribute("IronYardDuelPlayerA")
        local b = workspace:GetAttribute("IronYardDuelPlayerB")
        if workspace:GetAttribute("IronYardDuelSize") == 4 then
            local character = player.Character
            local a2 = workspace:GetAttribute("IronYardDuelPlayerA2")
            local b2 = workspace:GetAttribute("IronYardDuelPlayerB2")
            if not character or character:GetAttribute("IronYardLiveDuelEpoch") ~= fireEpoch
                or (player.UserId ~= a and player.UserId ~= b and player.UserId ~= a2 and player.UserId ~= b2)
                then return end
        elseif player.UserId ~= a and player.UserId ~= b then return end
    end

	local now = os.clock()
	local lastShot = lastLocalFire[weaponId] or -math.huge
	local readyAt = math.max(lastShot + config.fireCooldown * 1.015, nextLocalGlobalFireAt)
	if now < readyAt then
		-- One press during the remaining local cooldown is buffered once for
		-- semi-automatic weapons. No re-arm while a buffered shot wakes.
		if not bufferedShotCall
			and ShotBufferPolicy.arm(pendingShot, weaponId, config, now, readyAt) then
			local token = pendingShot.token
			local waitSeconds = math.max(0, readyAt - now)
			task.delay(waitSeconds + 0.004, function()
				if not ShotBufferPolicy.claim(pendingShot, weaponId, token, os.clock()) then
					return
				end
				bufferedShotCall = true
				fireWeapon(weaponId)
				bufferedShotCall = false
			end)
		end
		return
	end

    -- Automatic fire can wake before the render callback. Use any queued
    -- touch movement when sampling the ray for this shot.
    if applyTouchDrag then applyTouchDrag() end
	local ray = getAimRay()
	if not ray then
		return
	end

    -- Presentation uses the same pause window as the server burst policy.
    -- The server still classifies its own admitted shots independently.
    local followUp = (weaponId == "AssaultRifle" or weaponId == "VectorSMG") and now - lastShot < WeaponSpreadPolicy.RESET_SECONDS
	ShotBufferPolicy.cancel(pendingShot)
	lastLocalFire[weaponId] = now
    nextLocalGlobalFireAt = WeaponConfig.nextGlobalFireAt(weaponId, now)
    if ammo and ammo.capacity > 0 then
        ammo.loaded = math.max(0, ammo.loaded - 1)
        hud:setAmmo(weaponId, ammo.loaded, ammo.capacity, false)
    end
	visuals:kick(weaponId, followUp)
    hud:registerPredictedShot(weaponId, followUp)
    movementAudio:duckForShot(weaponId, now)
	visuals:playFireSound(weaponId, ray.Origin, true, followUp)
    -- Gamepad rumble mirrors the accepted local shot only; the server keeps
    -- every damage, cadence and hit decision.
    ControllerHaptics.fire(weaponId)


    if config.kind == "Raycast" or config.kind == "Pellet" then
        -- Predicted tracers are immediate but visually stop at local cover.
        -- Actual hit registration still uses the authoritative server ray.
        -- Persistent params and filter table: no allocation per fired shot.
        shotRaycastIgnore[1] = player.Character
        shotRaycastIgnore[2] = workspace.CurrentCamera
        shotRaycastParams.FilterDescendantsInstances = shotRaycastIgnore
        local hit = workspace:Raycast(ray.Origin, ray.Direction.Unit * config.range, shotRaycastParams)
        local length = hit and (hit.Position - ray.Origin).Magnitude or config.range
        visuals:drawTracer(ray.Origin, ray.Direction.Unit, length, nil, weaponId)
        -- Neither a character-hit cue nor a world mark is predicted:
        -- server spread and camera convergence can pick a different surface.
    end

	remotes.FireWeapon:FireServer({
		weaponId = weaponId,
        epoch = fireEpoch,
        rangeSession = PracticeMode.session(player),
        rangeDrill = drill and drill.id or nil,
		origin = ray.Origin,
		direction = ray.Direction.Unit,
	})
    -- Local onboarding only; never used as authoritative score or hit data.
    if not practice and not playerGui:GetAttribute("IronYardFirstShots") then
        playerGui:SetAttribute("IronYardFirstShots", 1)
    end
end

local function quickThrowKnife()
    local drill = PracticeMode.drill(player)
    if drill and (workspace:GetServerTimeNow() < drill.startsAt
        or not PracticeMode.permitsWeapon(drill, "Knife")) then return end
    local now = os.clock()
    local knife = WeaponConfig.get("Knife")
    -- A blocked quick-throw must not visually equip and immediately unequip
    -- a knife or play a hit effect for a shot that the server will reject.
    if now < nextLocalGlobalFireAt
        or now - (lastLocalFire.Knife or -math.huge) < knife.fireCooldown * 1.015 then
        return
    end
	local previousWeaponId = currentWeaponId
	equipWeapon("Knife")
	fireWeapon("Knife")

	if previousWeaponId ~= "Knife" then
		task.delay(0.18, function()
            if currentWeaponId == "Knife" then
                equipWeapon(previousWeaponId)
            end
		end)
	end
end

local function applyAirControl(deltaTime)
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root or isGrounded(humanoid) or localWallRunning then
		return
	end

	local inputDirection = getInputMoveDirection()
	if not inputDirection then
		return
	end

	local velocity = root.AssemblyLinearVelocity
	local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	local desiredSpeed = getAirControlSpeed(flatVelocity.Magnitude)
	local desiredFlatVelocity = inputDirection * desiredSpeed
	local adjustedFlatVelocity = moveVectorToward(flatVelocity, desiredFlatVelocity, MovementConfig.airControlAcceleration * deltaTime)

	root.AssemblyLinearVelocity = Vector3.new(adjustedFlatVelocity.X, velocity.Y, adjustedFlatVelocity.Z)
end

local function applyBoostThrust(deltaTime)
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root or not localBoosting or isGrounded(humanoid) or localWallRunning or localBoostFuel <= 0 then
		stopBoosting()
		return
	end

	local direction = getInputMoveDirection()
	local velocity = root.AssemblyLinearVelocity
	local throttle, ramp = getBoostThrottle()
	local maxUpSpeed = lerpNumber(MovementConfig.boostFeatherMaxUpSpeed, MovementConfig.boostMaxUpSpeed, ramp)
	local fallBrakeSpeed = lerpNumber(MovementConfig.boostFeatherFallBrakeSpeed, MovementConfig.boostFallBrakeSpeed, ramp)
	local liftedY = math.min(
		maxUpSpeed,
		velocity.Y + (MovementConfig.boostLiftAcceleration * throttle + getBoostGravityAssist()) * deltaTime
	)
	liftedY = math.max(liftedY, fallBrakeSpeed)

	local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	if direction then
		local horizontalThrottle = math.max(throttle, MovementConfig.boostFeatherHorizontalThrottle)
		local desiredSpeed = math.clamp(flatVelocity.Magnitude, MovementConfig.airControlBaseSpeed, MovementConfig.boostMaxHorizontalSpeed)
		local desiredFlatVelocity = direction * desiredSpeed
		flatVelocity = moveVectorToward(flatVelocity, desiredFlatVelocity, MovementConfig.boostForwardAcceleration * horizontalThrottle * deltaTime)
	end
	if flatVelocity.Magnitude > MovementConfig.boostMaxHorizontalSpeed then
		flatVelocity = flatVelocity.Unit * MovementConfig.boostMaxHorizontalSpeed
	end

	root.AssemblyLinearVelocity = Vector3.new(flatVelocity.X, liftedY, flatVelocity.Z)
	localBoostFuel = math.max(0, localBoostFuel - MovementConfig.boostFuelBurnPerSecond * throttle * deltaTime)
	hud:setBoostFuel(localBoostFuel / MovementConfig.boostFuelMax)

	local now = os.clock()
	if now - lastBoostUpdateAt > 0.08 then
		lastBoostUpdateAt = now
		remotes.MovementAction:FireServer({
			action = "BoostUpdate",
			direction = direction,
		})
	end
end

local function applyFallGravity(deltaTime)
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root or isGrounded(humanoid) or localWallRunning or localBoosting then
		return
	end

	local velocity = root.AssemblyLinearVelocity
	if velocity.Y >= MovementConfig.fallGravityStartSpeed then
		return
	end

	local extraFallGravity = workspace.Gravity * math.max(0, MovementConfig.fallGravityMultiplier - 1)
	local newY = math.max(-MovementConfig.maxFallSpeed, velocity.Y - extraFallGravity * deltaTime)
	root.AssemblyLinearVelocity = Vector3.new(velocity.X, newY, velocity.Z)
end

local function updateCameraFeel(deltaTime)
    local camera = getCamera()
    local _, humanoid, root = getCharacterParts()
    local followingPlayer = camera and humanoid and root and humanoid.Health > 0
        and camera.CameraType == Enum.CameraType.Custom and camera.CameraSubject == humanoid
    local now = os.clock()
    local slideRemaining = math.max(0, localSlidingUntil - now)
    local sliding = slideRemaining > 0
    movementAudio:update(followingPlayer and humanoid or nil, root, slideRemaining, deltaTime, now)
    FootstepDust.step(now)
    local motionHumanoid = followingPlayer and not GuiService.ReducedMotionEnabled and humanoid or nil
    if cameraMotion.humanoid ~= motionHumanoid then
        cameraMotion.humanoid = motionHumanoid
        cameraMotion.stanceOffset = STANDING_CAMERA_OFFSET
        cameraMotion.descentSpeed = 0
        cameraMotion.landingDepth = 0
        cameraMotion.landingAge = LANDING_CAMERA_SECONDS
        cameraRoll = 0
    end
    if not motionHumanoid then
        if humanoid and humanoid.CameraOffset ~= STANDING_CAMERA_OFFSET then
            humanoid.CameraOffset = STANDING_CAMERA_OFFSET
        end
        if followingPlayer and not scoped and camera.FieldOfView ~= baseFieldOfView then
            camera.FieldOfView = baseFieldOfView
        end
        return
    end

    local grounded = isGrounded(humanoid)
    local animationDt = math.min(deltaTime, 0.05)
    local stanceTarget = STANDING_CAMERA_OFFSET
    if sliding then
        stanceTarget = SLIDING_CAMERA_OFFSET
    elseif localWallRunning then
        local sideOffset = localWallSide == "Left" and 0.22 or -0.22
        stanceTarget = Vector3.new(sideOffset, -0.08, -0.48)
    end
    local stanceRate = sliding and 23 or 15
    if (stanceTarget - cameraMotion.stanceOffset).Magnitude < 0.001 then
        cameraMotion.stanceOffset = stanceTarget
    else
        cameraMotion.stanceOffset = cameraMotion.stanceOffset:Lerp(
            stanceTarget, 1 - math.exp(-stanceRate * animationDt))
    end

    -- Floor contact can zero vertical velocity, so use the last airborne sample.
    if grounded then
        if cameraMotion.descentSpeed > 22 and deltaTime <= 0.12 then
            local impact = math.clamp((cameraMotion.descentSpeed - 22) / 68, 0, 1)
            cameraMotion.landingDepth = impact * ((scoped or sliding) and 0.09 or 0.23)
            cameraMotion.landingAge = 0
        end
        cameraMotion.descentSpeed = 0
    else
        cameraMotion.descentSpeed = math.max(0, -root.AssemblyLinearVelocity.Y)
    end
    local landingProgress = math.min(cameraMotion.landingAge / LANDING_CAMERA_SECONDS, 1)
    local envelope = math.min(landingProgress / 0.20, (1 - landingProgress) / 0.80)
    local landingDip = cameraMotion.landingDepth * envelope * envelope * (3 - 2 * envelope)
    cameraMotion.landingAge = math.min(cameraMotion.landingAge + animationDt, LANDING_CAMERA_SECONDS)
    local offset = cameraMotion.stanceOffset - UP * landingDip
    if humanoid.CameraOffset ~= offset then
        humanoid.CameraOffset = offset
    end

	local targetRoll = 0
	if localWallRunning then
		targetRoll = localWallSide == "Left" and -7 or 7
	elseif sliding then
		targetRoll = -1.2
	end

	cameraRoll += (targetRoll - cameraRoll) * (1 - math.exp(-10 * animationDt))
	if math.abs(cameraRoll) > 0.01 then
		camera.CFrame *= CFrame.Angles(0, 0, math.rad(cameraRoll))
	end

	if scoped then
		return
	end

	local fovBonus = 0
	if sprinting then
		fovBonus += 4
	end
	if sliding then
		fovBonus += 7
	end
	if localWallRunning then
		fovBonus += 5
	elseif not grounded then
		fovBonus += 2
	end

	local targetFov = baseFieldOfView + fovBonus
	camera.FieldOfView += (targetFov - camera.FieldOfView) * (1 - math.exp(-8 * animationDt))
end

-- One automatic-fire task across mouse, controller and touch, including
-- devices that switch inputs while a trigger is already down.
-- Semi-auto weapons still require a fresh button press. Server cadence and
-- authoritative ammo remain the final decision for every request.
local mouseFireHeld = false
local gamepadFireHeld = false
local touchFireHeld = false
local gamepadAimHeld = false
local gamepadSprintHeld = false
local gamepadJumpHeld = false
local keyboardJumpHeld = false
local touchJumpHeld = false
local updateTouchJump, releaseTouchJump
local nativeJumpButton, updateTouchLayout
local primaryFireTaskActive = false

local function beginHeldFire(gamepad, touch)
    if combatInputBlocked() then return end
    local previouslyHeld = mouseFireHeld or gamepadFireHeld or touchFireHeld
    if touch then
        if touchFireHeld then return end
        touchFireHeld = true
    elseif gamepad then
        if gamepadFireHeld then return end
        gamepadFireHeld = true
    else
        if mouseFireHeld then return end
        mouseFireHeld = true
    end
    if not previouslyHeld then fireWeapon(currentWeaponId) end
    if primaryFireTaskActive then return end
    primaryFireTaskActive = true
    task.spawn(function()
        while mouseFireHeld or gamepadFireHeld or touchFireHeld do
            local weapon = WeaponConfig.get(currentWeaponId)
            -- Poll once per real automatic cooldown instead of 2.5 times
            -- per cooldown. Keep the single task alive during a semi-auto
            -- weapon swap, so re-equipping the AR resumes held fire.
            task.wait(AutomaticFireCadence.remaining(weapon, lastLocalFire[currentWeaponId],
                nextLocalGlobalFireAt, os.clock()))
            if (mouseFireHeld or gamepadFireHeld or touchFireHeld)
                and not combatInputBlocked()
                and AutomaticFireCadence.isAutomatic(WeaponConfig.get(currentWeaponId)) then
                fireWeapon(currentWeaponId)
            end
        end
        primaryFireTaskActive = false
    end)
end

local function releaseControllerInputs()
    gamepadFireHeld = false
    gamepadJumpHeld = false
    if gamepadAimHeld then
        gamepadAimHeld = false
        setScoped(false)
    end
    if gamepadSprintHeld then
        gamepadSprintHeld = false
        setSprinting(false)
    end
    if not touchJumpHeld then stopBoosting() end
end

clearHeldCombatInput = function()
    if releaseTouchFire then releaseTouchFire() end
    if releaseTouchJump then releaseTouchJump() end
    mouseFireHeld = false
    keyboardJumpHeld = false
    releaseControllerInputs()
    setScoped(false)
    setSprinting(false)
    if visuals and visuals.cancelInspect then visuals:cancelInspect() end
    ShotBufferPolicy.cancel(pendingShot)
    bufferedShotCall = false
end

UserInputService.WindowFocusReleased:Connect(clearHeldCombatInput)
UserInputService.GamepadDisconnected:Connect(releaseControllerInputs)
GuiService.MenuOpened:Connect(function()
    clearHeldCombatInput()
    if updateTouchVisibility then updateTouchVisibility() end
end)
GuiService.MenuClosed:Connect(function()
    applyMenuMouseState(hud:isSettingsOpen())
    if updateTouchVisibility then updateTouchVisibility() end
end)

local function onGamepadPressed(input, gameProcessed)
    if not GamepadCombatPolicy.isGamepad(input.UserInputType.Name) then
        return false
    end
    local action = GamepadCombatPolicy.action(input.KeyCode.Name)
    if action == "JUMP" then
        -- Core Roblox jump may mark ButtonA as processed; keep its held
        -- state for aerial boost but never override native jumping.
        gamepadJumpHeld = not combatInputBlocked()
    end
    if gameProcessed or GuiService.MenuIsOpen then return true end
    if input.KeyCode == Enum.KeyCode.DPadUp and gamepadAimHeld then return true end
    if action == "SETTINGS" then
        hud:toggleSettings()
        return true
    end
    if combatInputBlocked() then return true end
    if action == "FIRE" then
        beginHeldFire(true)
    elseif action == "AIM" then
        gamepadAimHeld = true
        setScoped(true)
    elseif action == "RELOAD" then
        requestReload()
    elseif action == "NEXT_WEAPON" or action == "PREVIOUS_WEAPON" then
        local nextId = GamepadCombatPolicy.cycle(WeaponConfig.All,
            currentWeaponId, action == "NEXT_WEAPON" and 1 or -1)
        if nextId then equipWeapon(nextId) end
    elseif action == "RIFLE" then
        equipWeapon("AssaultRifle", false, true)
    elseif action == "KNIFE" then
        equipWeapon("Knife")
    elseif action == "THROW_KNIFE" then
        quickThrowKnife()
    elseif action == "SLIDE" then
        requestSlide()
    elseif action == "SPRINT" then
        gamepadSprintHeld = true
        setSprinting(true)
    elseif action == "JUMP" then
        requestJumpMovement()
    end
    return true
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if playerGui:GetAttribute("IronYardHub") then return end
    if onGamepadPressed(input, gameProcessed) then return end
    if input.KeyCode == Enum.KeyCode.Space then
        -- Roblox can consume its own jump input before a boost hold begins.
        keyboardJumpHeld = not combatInputBlocked() and UserInputService:GetFocusedTextBox() == nil
    end
    if gameProcessed or GuiService.MenuIsOpen then return end

	if input.KeyCode == Enum.KeyCode.M then
		hud:toggleSettings()
		return
	end

    if combatInputBlocked() then return end
    if input.KeyCode == Enum.KeyCode.X then visuals:inspect() return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
        beginHeldFire(false)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		setScoped(true)
	elseif input.KeyCode == Enum.KeyCode.Space then
		requestJumpMovement()
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		setSprinting(true)
	elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
		requestSlide()
	elseif input.KeyCode == Enum.KeyCode.One then
		equipWeapon("AssaultRifle", false, true)
    elseif input.KeyCode == Enum.KeyCode.Two then
        equipWeapon("Pistol", false, true)
    elseif input.KeyCode == Enum.KeyCode.Three then
        equipWeapon("Shotgun", false, true)
    elseif input.KeyCode == Enum.KeyCode.Four then
        equipWeapon("Sniper", false, true)
    elseif input.KeyCode == Enum.KeyCode.Five then
        equipWeapon("Knife")
	elseif input.KeyCode == Enum.KeyCode.R then
        requestReload()
    elseif input.KeyCode == Enum.KeyCode.Q then
		quickThrowKnife()
    elseif input.KeyCode == Enum.KeyCode.F then
        visuals:inspect()
	end
end)

UserInputService.InputEnded:Connect(function(input)
    if GamepadCombatPolicy.isGamepad(input.UserInputType.Name) then
        local action = GamepadCombatPolicy.action(input.KeyCode.Name)
        if action == "FIRE" then
            gamepadFireHeld = false
        elseif action == "AIM" then
            gamepadAimHeld = false
            setScoped(false)
        elseif action == "SPRINT" then
            gamepadSprintHeld = false
            setSprinting(false)
        elseif action == "JUMP" then
            gamepadJumpHeld = false
            if not touchJumpHeld then stopBoosting() end
        end
        return
    end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
        mouseFireHeld = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		setScoped(false)
	elseif input.KeyCode == Enum.KeyCode.Space then
        keyboardJumpHeld = false
		if not touchJumpHeld then stopBoosting() end
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		setSprinting(false)
	end
end)

UserInputService.JumpRequest:Connect(function()
    if not combatInputBlocked() then requestJumpMovement() end
end)

local function advanceFeedbackEpoch(epoch)
    if epoch <= feedbackEpoch then return end
    feedbackEpoch = epoch
    hud:resetCombatFeedback()
end

remotes.WeaponFeedback.OnClientEvent:Connect(function(message)
    if typeof(message) ~= "table" or not PracticeMode.matches(player, message.rangeSession) then return end

    if message.kind == "Hit" or message.kind == "Protected" then
        if not FireEpochPolicy.acceptFeedback(message.epoch,
            workspace:GetAttribute("IronYardFireEpoch"), feedbackEpoch) then return end
        advanceFeedbackEpoch(message.epoch)
        if message.kind == "Hit" then
            if message.rangePower then
                playerGui:SetAttribute(PracticeMode.IMPACT_ATTRIBUTE,PracticeMode.packImpact(message))
            end
            hud:showHitFeedback(message)
            if workspace:GetAttribute("IronYardMatchMode")=="SURVIVAL"
                and workspace:GetAttribute("IYSurvivalStage")=="WAVE"
                and workspace:GetAttribute("IYSurvivalWave")==1
                and playerGui:GetAttribute("TZOnboardingHit")~=true then
                playerGui:SetAttribute("TZOnboardingHit",true)
            end
            -- Confirmed hit verdict only: predicted shots never vibrate as hits.
            ControllerHaptics.hit(message.headshot == true, message.killed == true)
            if typeof(message.hitPosition) == "Vector3" then
                visuals:drawConfirmedHit(message.hitPosition, message.headshot, message.killed)
            end
        else
            hud:showProtectedFeedback()
        end
    elseif message.kind == "Ammo" and typeof(message.weaponId) == "string"
        and typeof(message.capacity) == "number" and typeof(message.loaded) == "number" then
        -- Replication of attributes and reliable remotes can interleave.
        -- Ignore old-round ammo snapshots even if they arrive after the
        -- server's fresh-magazine response or the newer round attribute.
        if not FireEpochPolicy.acceptAmmo(message.epoch,
            workspace:GetAttribute("IronYardFireEpoch"), latestAmmoEpoch) then return end
        latestAmmoEpoch = message.epoch
        advanceFeedbackEpoch(message.epoch)
        local previousAmmo = ammoByWeapon[message.weaponId]
        ammoByWeapon[message.weaponId] = {
            loaded = message.loaded,
            capacity = message.capacity,
            reloading = message.reloading == true,
            reloadEndsAt = message.reloadEndsAt,
        }
        hud:setAmmo(message.weaponId, message.loaded, message.capacity,
            message.reloading == true, message.reloadEndsAt)
        -- One short confirmation when the server starts a reload, never on a
        -- repeated snapshot of the same reload.
        if message.reloading == true and message.weaponId == currentWeaponId
            and not (previousAmmo and previousAmmo.reloading == true) then
            ControllerHaptics.pulse("Reload")
        end
        if not PracticeMode.active(player) and message.reloading == true and message.capacity > 0
            and workspace:GetAttribute("NeonMatchPhase") == "LIVE"
            and workspace:GetAttribute("IronYardMatchMode") == "FFA"
            and FireEpochPolicy.matches(message.epoch, workspace:GetAttribute("IronYardFireEpoch"))
            and playerGui:GetAttribute("IronYardFirstReload") ~= true then
            playerGui:SetAttribute("IronYardFirstReload", true)
        end
        -- A valid server Ammo update, not an unconfirmed request, ends ADS.
        if WeaponAimReloadPolicy.releaseOnConfirmedReload(currentWeaponId,
            message.weaponId, message.reloading, scoped) then
            setScoped(false)
        end
        visuals:setReloading(message.weaponId, message.reloading == true,
            message.loaded, message.capacity, message.reloadEndsAt)
        -- Server-confirmed empty magazine: ask for the reload once without
        -- requiring another trigger press. The server still owns acceptance.
        local _, humanoid = getCharacterParts()
        if AutoReloadPolicy.shouldReload(autoReload, os.clock(),
            message.weaponId, currentWeaponId, message.loaded, message.capacity,
            message.reloading == true, humanoid ~= nil and humanoid.Health > 0,
            not combatInputBlocked()
                and (workspace:GetAttribute("NeonMatchPhase") == "LIVE"
                    or PracticeMode.active(player))) then
            requestReload()
        end
    elseif message.kind == "OutOfAmmo" and message.weaponId == currentWeaponId then
        requestReload()
	end
end)

remotes.WeaponFx.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "table" then
		return
	end

    if PracticeMode.active(player) and message.kind ~= "PlayerTracer" then return end

	if message.kind == "FireSound" and message.shooterUserId ~= player.UserId and typeof(message.origin) == "Vector3" then
		visuals:playFireSound(message.weaponId, message.origin)
    elseif message.kind == "PlayerTracer"
        and typeof(message.origin) == "Vector3"
        and typeof(message.direction) == "Vector3"
        and typeof(message.length) == "number" then
        local ownShot = message.shooterUserId == player.UserId
        local practice = PracticeMode.active(player)
        if ownShot then
            if not PracticeMode.matches(player, message.rangeSession)
                or not FireEpochPolicy.acceptFeedback(message.epoch,
                    workspace:GetAttribute("IronYardFireEpoch"), feedbackEpoch)
                or (not practice and workspace:GetAttribute("NeonMatchPhase") ~= "LIVE") then return end
            advanceFeedbackEpoch(message.epoch)
        elseif practice or not FireEpochPolicy.acceptFeedback(message.epoch,
            workspace:GetAttribute("IronYardFireEpoch"), feedbackEpoch) then
            return
        else
            visuals:playFireSound(message.weaponId, message.origin)
        end

        local cameraNow = workspace.CurrentCamera
        local fullLength = math.clamp(message.length, 0, 1500)
        local direction = message.direction
        if not cameraNow or direction.Magnitude <= 0.01 then return end
        local originDistance = (cameraNow.CFrame.Position - message.origin).Magnitude
        if originDistance >= 220 then return end
        local unit = direction.Unit
        local primaryPosition = typeof(message.impactNormal) == "Vector3"
            and message.origin + unit * fullLength or nil
        local pellets = typeof(message.pelletImpacts) == "table" and message.pelletImpacts or nil
        local remoteAccepted = not ownShot and RemoteCombatFxBudget.allow(
            remoteFxState, os.clock(), player:GetAttribute("IronYardGraphicsPreset"),
            UserInputService.TouchEnabled, originDistance, "PLAYER")
        if ownShot then
            if primaryPosition then
                visuals:drawImpact(primaryPosition, message.impactNormal, message.impactMaterial)
                visuals:playImpactSound(primaryPosition, message.impactMaterial, message.weaponId)
            elseif pellets then
                local contact = pellets[1]
                if typeof(contact) == "table" then
                    visuals:playImpactSound(contact.position, contact.material, message.weaponId)
                end
            end
        elseif remoteAccepted then
            if fullLength > 0.1 then
                visuals:drawTracer(message.origin, unit, fullLength, nil, message.weaponId)
                visuals:drawMuzzleFlash(message.origin, nil, unit, nil, message.weaponId)
            end
            if primaryPosition then
                visuals:drawImpact(primaryPosition, message.impactNormal, message.impactMaterial)
            end
        end
        if (ownShot or remoteAccepted) and pellets then
            visuals:drawPelletImpacts(pellets)
        end
    elseif message.kind == "BotTracer"
        and typeof(message.origin) == "Vector3"
        and typeof(message.direction) == "Vector3"
        and typeof(message.length) == "number" then
        -- Bot shots also carry sound in their one authoritative packet.
        -- Audio is not starved by the distant-tracer token budget.
        visuals:playFireSound(message.weaponId, message.origin)
        local distance = math.clamp(message.length, 0, 140)
        local cameraNow = workspace.CurrentCamera
        -- Do not allocate tracer/muzzle parts for shots beyond the local
        -- view distance (especially expensive with four simultaneous bots).
        -- The same graphics budget already limits impact debris and muzzle
        -- flashes. Apply it to remote bot tracers too: ECO/BALANCED Android
        -- should not allocate streak Parts for distant firefights.
        local visualDistance = cameraNow
            and (cameraNow.CFrame.Position - message.origin).Magnitude or math.huge
        local botFxBudget = CombatVfxProfile.budget(
            player:GetAttribute("IronYardGraphicsPreset"),
            UserInputService.TouchEnabled, visualDistance)
        if cameraNow and (cameraNow.CFrame.Position - message.origin).Magnitude < 195
            and botFxBudget
            and message.direction.Magnitude > 0.01 and distance > 1
            and RemoteCombatFxBudget.allow(remoteFxState, os.clock(),
                player:GetAttribute("IronYardGraphicsPreset"),
                UserInputService.TouchEnabled, visualDistance, "BOT") then
            local accent = typeof(message.color) == "Color3" and message.color or nil
            visuals:drawTracer(message.origin, message.direction.Unit, distance, accent)
            visuals:drawMuzzleFlash(message.origin, accent, message.direction.Unit,
                nil, message.weaponId)
            if typeof(message.impactNormal) == "Vector3" then
                visuals:drawImpact(message.origin + message.direction.Unit * distance,
                    message.impactNormal, message.impactMaterial)
            end
        end
	end
end)

remotes.MovementState.OnClientEvent:Connect(function(message)
	if typeof(message) ~= "table" then
		return
	end

	if message.sliding == true and not playerGui:GetAttribute("IronYardFirstSlide") then
        playerGui:SetAttribute("IronYardFirstSlide", true)
    end

    if typeof(message.boostFuel) == "number" then
		local maxFuel = typeof(message.boostFuelMax) == "number" and message.boostFuelMax or MovementConfig.boostFuelMax
		localBoostFuel = math.clamp(message.boostFuel, 0, maxFuel)
		hud:setBoostFuel(localBoostFuel / maxFuel)
	end

	if message.wallRunning == false then
		stopLocalWallRun(false)
	elseif message.wallRunning == true then
		localWallRunning = true
		localWallSide = message.wallSide
	end

	if message.boosting == false then
		localBoosting = false
		localBoostStartedAt = -math.huge
	end
end)

player.CharacterRemoving:Connect(clearHeldCombatInput)
local reloadDeathConnection
local function bindReloadLife(character)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or player.Character ~= character then return end
    if reloadDeathConnection then reloadDeathConnection:Disconnect() end
    reloadDeathConnection = humanoid.Died:Connect(function()
        visuals:setReloading(currentWeaponId, false)
        ShotBufferPolicy.cancel(pendingShot)
        bufferedShotCall = false
    end)
end
player.CharacterAdded:Connect(bindReloadLife)
if player.Character then task.spawn(bindReloadLife, player.Character) end

player.CharacterAdded:Connect(function(character)
    task.defer(function()
        if player.Character ~= character then return end
        -- Respawn with the same equipped weapon used to preserve sniper ADS
        -- and an outdated scope overlay. Always release ADS on a new life.
        clearHeldCombatInput()
		enforceFirstPerson()
		setSprinting(false)
		stopLocalWallRun(false)
		localBoostFuel = MovementConfig.boostFuelMax
		localSlidingUntil = -math.huge
        lastLocalSlideAt = -math.huge
        lastLocalSlideJumpAt = -math.huge
		localBoosting = false
		localBoostStartedAt = -math.huge
		lastGroundedAt = os.clock()
        ammoByWeapon = {}
        lastLocalFire = {}
        AutoReloadPolicy.reset(autoReload)
        equipWeapon(currentWeaponId)
		hud:setBoostFuel(1)
		applyLocalMoveSpeed()
	end)
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	task.defer(enforceFirstPerson)
end)

-- FFA rounds and each 1v1 bout have separate authoritative combat epochs.
-- If the new epoch's Ammo event arrives before this attribute, retain that
-- already-current snapshot. Otherwise discard stale magazines and display
-- the server's known full-magazine reset until the next Ammo event arrives.
observedFireEpoch = workspace:GetAttribute("IronYardFireEpoch") or 0
workspace:GetAttributeChangedSignal("IronYardFireEpoch"):Connect(function()
    local epoch = workspace:GetAttribute("IronYardFireEpoch")
    if not FireEpochPolicy.valid(epoch) or epoch <= observedFireEpoch then return end
    observedFireEpoch = epoch
    localSlidingUntil = -math.huge
    lastLocalSlideAt = -math.huge
    lastLocalSlideJumpAt = -math.huge
    advanceFeedbackEpoch(epoch)
    if PracticeMode.active(player) then return end
    if releaseTouchFire then releaseTouchFire() end
    lastLocalFire = {}
    nextLocalGlobalFireAt = 0
    lastReloadRequestAt = -math.huge
    AutoReloadPolicy.reset(autoReload)
    if latestAmmoEpoch < epoch then
        ammoByWeapon = {}
        local config = WeaponConfig.get(currentWeaponId)
        if config and config.magazineSize then
            hud:setAmmo(currentWeaponId, config.magazineSize,
                config.magazineSize, false)
        end
        visuals:setReloading(currentWeaponId, false)
    end
end)

-- A new round resets the authoritative aim timer. Reannounce held aim once.
local function syncDuelMenuInput()
    if (playerGui:GetAttribute("IronYardHub") or playerGui:GetAttribute("IronYardDuelMenuOpen") or playerGui:GetAttribute("IronYardSpectating"))
        and clearHeldCombatInput then
        clearHeldCombatInput()
    end
    applyMenuMouseState(hud:isSettingsOpen())
    if updateTouchVisibility then updateTouchVisibility() end
end
playerGui:GetAttributeChangedSignal("IronYardDuelMenuOpen"):Connect(syncDuelMenuInput)
playerGui:GetAttributeChangedSignal("IronYardHub"):Connect(syncDuelMenuInput)
player:GetAttributeChangedSignal("KitADS"):Connect(applyMouseSensitivity)
for _,key in ipairs({"Slot","Main1","Main2","Main3","Side1","Side2","Side3"}) do
    player:GetAttributeChangedSignal("Kit"..key):Connect(refreshTouchSelection)
end
playerGui:GetAttributeChangedSignal("IronYardSpectating"):Connect(syncDuelMenuInput)
workspace:GetAttributeChangedSignal("IronYardDedicatedDuel"):Connect(syncDuelMenuInput)
player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(function()
    clearHeldCombatInput()
    setScoped(false)
    hud:resetCombatFeedback()
    lastLocalFire = {}
    ammoByWeapon = {}
    AutoReloadPolicy.reset(autoReload)
    ShotBufferPolicy.cancel(pendingShot)
    bufferedShotCall = false
    lastReloadRequestAt = -math.huge
    visuals:setReloading(currentWeaponId, false)
    equipWeapon(currentWeaponId)
    hud:setSettingsOpen(false)
    syncDuelMenuInput()
end)
workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(function()
    syncDuelMenuInput()
    if PracticeMode.active(player) then return end
    local newPhase = workspace:GetAttribute("NeonMatchPhase")
    if newPhase ~= "LIVE" then visuals:setReloading(currentWeaponId, false) end
    if newPhase ~= "LIVE" and newPhase ~= "COUNTDOWN" then
        -- Releasing an old trigger during results or duel breaks must not
        -- silently fire shots as soon as the next match starts.
        clearHeldCombatInput()
    elseif scoped and newPhase == "LIVE" then
        remotes.SetAiming:FireServer(true, PracticeMode.session(player))
    end
end)

-- Native camera first (priority Camera), then local movement and camera feel,
-- then the weapon viewmodel (+2). Avoid a stale gun pose on fast touch turns.
RunService:BindToRenderStep("IronYardClientCameraFeel",
    Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
	if hud and hud:isSettingsOpen() then
		applyMenuMouseState(true)
	end

    local blocked = combatInputBlocked()
    if updateTouchJump then updateTouchJump(blocked) end
	showLocalBody()
    if not blocked then tryStartWallRun() end
	updateLocalWallRun()
	applyBoostThrust(deltaTime)
    if not blocked then applyAirControl(deltaTime) end
	applyFallGravity(deltaTime)
    if applyTouchDrag then applyTouchDrag() end
	updateCameraFeel(deltaTime)

    -- Local-only reticle feedback. The scope/ADS dot hides hip-fire bars
    -- independently; authoritative spread/hits are still server-owned.
    -- One character lookup serves reticle and boost for this frame only.
    local _, humanoid = getCharacterParts()
    local moveAmount = humanoid and humanoid.Health > 0
        and humanoid.MoveDirection.Magnitude or 0
    hud:updateCrosshair(moveAmount, sprinting)
    hud:updateReloadProgress()

	if isGrounded(humanoid) then
		lastGroundedAt = os.clock()
		stopBoosting()
		localBoostFuel = math.min(
			MovementConfig.boostFuelMax,
			localBoostFuel + MovementConfig.boostFuelRegenPerSecond * deltaTime
		)
		hud:setBoostFuel(localBoostFuel / MovementConfig.boostFuelMax)
	elseif (keyboardJumpHeld or gamepadJumpHeld or touchJumpHeld) and not localWallRunning and not blocked then
		startBoosting()
	end
end)

enforceFirstPerson()
hud:setBoostFuel(localBoostFuel / MovementConfig.boostFuelMax)
equipWeapon(currentWeaponId)

-- Observe the native jump button without taking over Roblox's jump input.
if UserInputService.TouchEnabled then
    -- Give a quick tap time to finish before arming the boost.
    local BOOST_HOLD_SECONDS = 0.18
    local jumpFrame, jumpGui
    local jumpConnections = {}
    local jumpTouch, jumpHumanoid, jumpPressedAt

    releaseTouchJump = function()
        jumpTouch, jumpHumanoid = nil, nil
        local wasHeld = touchJumpHeld
        touchJumpHeld = false
        if wasHeld and not keyboardJumpHeld and not gamepadJumpHeld then stopBoosting() end
    end

    local function jumpAvailable()
        local phase = workspace:GetAttribute("NeonMatchPhase")
        return nativeJumpButton and nativeJumpButton.Parent == jumpFrame and jumpFrame.Parent == jumpGui
            and jumpGui.Parent == playerGui and nativeJumpButton.Visible and jumpFrame.Visible and jumpGui.Enabled
            and (phase == "LIVE" or phase == "COUNTDOWN" or PracticeMode.active(player))
            and not GamepadCombatPolicy.isGamepad(UserInputService:GetLastInputType().Name)
    end

    updateTouchJump = function(blocked)
        if not jumpTouch then return end
        local _, humanoid = getCharacterParts()
        if blocked or not jumpAvailable() or humanoid ~= jumpHumanoid or humanoid.Health <= 0
            or jumpTouch.UserInputState == Enum.UserInputState.End
            or jumpTouch.UserInputState == Enum.UserInputState.Cancel then
            releaseTouchJump()
            return
        end
        touchJumpHeld = os.clock() - jumpPressedAt >= BOOST_HOLD_SECONDS
    end

    local function refreshJumpLayout()
        if updateTouchLayout then task.defer(updateTouchLayout) end
    end

    local function clearJumpButton()
        for _, connection in ipairs(jumpConnections) do connection:Disconnect() end
        table.clear(jumpConnections)
        nativeJumpButton, jumpFrame, jumpGui = nil, nil, nil
        releaseTouchJump()
    end

    local function bindJumpButton(candidate)
        if candidate.Name ~= "JumpButton" or not candidate:IsA("GuiButton") then return end
        local frame = candidate.Parent
        local gui = frame and frame.Parent
        if not gui or gui.Parent ~= playerGui or gui.Name ~= "TouchGui" or not gui:IsA("ScreenGui")
            or frame.Name ~= "TouchControlFrame" or not frame:IsA("GuiObject") then return end
        clearJumpButton()
        nativeJumpButton, jumpFrame, jumpGui = candidate, frame, gui
        jumpConnections[1] = candidate.InputBegan:Connect(function(input)
            if candidate ~= nativeJumpButton or jumpTouch or input.UserInputType ~= Enum.UserInputType.Touch
                or input.UserInputState ~= Enum.UserInputState.Begin
                or combatInputBlocked() or not jumpAvailable() then return end
            local _, humanoid = getCharacterParts()
            if not humanoid or humanoid.Health <= 0 then return end
            jumpTouch, jumpHumanoid, jumpPressedAt = input, humanoid, os.clock()
        end)
        jumpConnections[2] = candidate:GetPropertyChangedSignal("AbsolutePosition"):Connect(refreshJumpLayout)
        jumpConnections[3] = candidate:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshJumpLayout)
        refreshJumpLayout()
    end

    playerGui.DescendantAdded:Connect(bindJumpButton)
    playerGui.DescendantRemoving:Connect(function(descendant)
        if descendant ~= nativeJumpButton then return end
        clearJumpButton()
        refreshJumpLayout()
    end)
    local nativeGui = playerGui:FindFirstChild("TouchGui")
    local nativeFrame = nativeGui and nativeGui:FindFirstChild("TouchControlFrame")
    local nativeButton = nativeFrame and nativeFrame:FindFirstChild("JumpButton")
    if nativeButton then bindJumpButton(nativeButton) end

    UserInputService.TouchEnded:Connect(function(input)
        if input == jumpTouch then releaseTouchJump() end
    end)
end

-- IRON YARD / SAFE AREA Android FPS controls: responsive and mutually exclusive
-- with the full-screen results card. Roblox still owns the native joystick/jump.
if UserInputService.TouchEnabled then
    local touchGui = Instance.new("ScreenGui")
    touchGui.Name = "NeonStrikeTouchControls"
    touchGui.IgnoreGuiInset = false
    touchGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    touchGui.ResetOnSpawn = false
    touchGui.DisplayOrder = 30
    touchGui.Enabled = false
    touchGui.Parent = playerGui

    local touchRoot = Instance.new("Frame")
    touchRoot.Name = "TouchSafeArea"
    touchRoot.BackgroundTransparency = 1
    touchRoot.BorderSizePixel = 0
    touchRoot.Size = UDim2.fromScale(1, 1)
    touchRoot.Parent = touchGui

    local allButtons = {}
    local function button(name, label)
        -- Positions are assigned after the safe-area viewport is measured.
        local b = Instance.new("TextButton")
        b.Name = name
        b.AnchorPoint = Vector2.new(0, 0)
        b.Position = UDim2.fromOffset(0, 0)
        b.Size = UDim2.fromOffset(0, 0)
        b.Font = Enum.Font.GothamBold
        b.Text = label
        -- TextScaled without a maximum fills entire buttons with huge glyphs,
        -- covering neighboring actions on landscape Android screenshots.
        -- Limit visual typography while retaining the exact touch rectangles.
        b.TextScaled = true
        b.TextWrapped = false
        local textLimit = Instance.new("UITextSizeConstraint")
        textLimit.MinTextSize = 10
        textLimit.MaxTextSize = name == "Fire" and 19 or 16
        textLimit.Parent = b
        b.BackgroundColor3 = Color3.fromRGB(38, 45, 43)
        b.BackgroundTransparency = 0.17
        b.TextColor3 = Color3.fromRGB(250, 239, 213)
        b.AutoButtonColor = true
        b.Active = true
        b.Parent = touchRoot
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = b
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 2
        stroke.Color = Color3.fromRGB(204, 165, 94)
        stroke.Parent = b
        allButtons[name] = b
        return b
    end

    local fire = button("Fire", "FIRE")
    local aim = button("Aim", "AIM")
    local sprint = button("Sprint", "RUN")
    local slide = button("Slide", "SLIDE")
    local reload = button("Reload", "RLD")
    hud:bindTouchReloadButton(reload)
    local rifle = button("AssaultRifle", "AR")
    local pistol = button("Pistol", "P")
    local shotgun = button("Shotgun", "SG")
    local sniper = button("Sniper", "S")
    local knife = button("Knife", "K")
    touchWeaponButtons = {
        AssaultRifle = rifle, Pistol = pistol, Shotgun = shotgun,
        Sniper = sniper, Knife = knife,
    }

    local layoutReady = false
    local heldFireInput = nil
    local heldStateConnection = nil
    local heldDeathConnection = nil
    local dragDelta = Vector2.zero
    local aimPreset = player:GetAttribute("IronYardFireAimPreset")
    local lastTouchPosition
    player:GetAttributeChangedSignal("IronYardFireAimPreset"):Connect(function()
        aimPreset = player:GetAttribute("IronYardFireAimPreset")
    end)

    releaseTouchFire = function(preserveDrag)
        if heldStateConnection then
            heldStateConnection:Disconnect()
            heldStateConnection = nil
        end
        if heldDeathConnection then
            heldDeathConnection:Disconnect()
            heldDeathConnection = nil
        end
        heldFireInput = nil
        touchFireHeld = false
        if preserveDrag ~= true then dragDelta = Vector2.zero end
        lastTouchPosition = nil
    end

    updateTouchActions = function()
        local neutral = Color3.fromRGB(38, 45, 43)
        local active = Color3.fromRGB(106, 117, 90)
        aim.BackgroundColor3 = scoped and active or neutral
        aim.Text = scoped and "ADS" or "AIM"
        sprint.BackgroundColor3 = sprinting and active or neutral
    end

    updateTouchVisibility = function()
        local phase = workspace:GetAttribute("NeonMatchPhase")
        local playable = not combatInputBlocked()
            and (phase == "LIVE" or phase == "COUNTDOWN" or PracticeMode.active(player))
        local controllerActive = GamepadCombatPolicy.isGamepad(
            UserInputService:GetLastInputType().Name)
        local enabled = playable and not controllerActive and layoutReady
        if not enabled then releaseTouchFire() end
        if not playable then
            if scoped then setScoped(false) end
            if sprinting then setSprinting(false) end
        end
        touchGui.Enabled = enabled
    end

    local function layoutControls()
        local viewport = touchRoot.AbsoluteSize
        if viewport.X < TouchLayout.MIN_WIDTH or viewport.Y < TouchLayout.MIN_HEIGHT then
            layoutReady = false
            updateTouchVisibility()
            return
        end
        local preset = player:GetAttribute("IronYardTouchSizePreset")
        if preset ~= "COMPACT" and preset ~= "STANDARD" and preset ~= "LARGE" then
            preset = "STANDARD"
        end
        local jumpBounds
        if nativeJumpButton then
            local offset = nativeJumpButton.AbsolutePosition - touchRoot.AbsolutePosition
            local size = nativeJumpButton.AbsoluteSize
            jumpBounds = { x = offset.X, y = offset.Y, w = size.X, h = size.Y }
        end
        local positions = TouchLayout.compute(viewport.X, viewport.Y, preset, jumpBounds)
        TouchLayout.place(viewport.X,viewport.Y,positions,jumpBounds,Kit.decodePlacement(Kit.read(player,"Placement")))
        if Kit.read(player,"Hand") == "Left" then TouchLayout.swapAim(positions) end
        local valid, reason = TouchLayout.check(viewport.X, viewport.Y, positions)
        layoutReady = valid
        if not valid then
            warn("[IRON YARD] Touch controls are out of safe bounds: " .. tostring(reason))
        else
            for name, b in pairs(allButtons) do
                local rect = positions[name]
                b.Position = UDim2.fromOffset(rect.x, rect.y)
                b.Size = UDim2.fromOffset(rect.w, rect.h)
            end
        end
        updateTouchVisibility()
    end
    updateTouchLayout = layoutControls
    touchRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutControls)
    touchRoot:GetPropertyChangedSignal("AbsolutePosition"):Connect(layoutControls)
    player:GetAttributeChangedSignal("IronYardTouchSizePreset"):Connect(layoutControls)
    player:GetAttributeChangedSignal("KitHand"):Connect(layoutControls)
    player:GetAttributeChangedSignal("KitPlacement"):Connect(layoutControls)
    task.defer(layoutControls)

    refreshTouchSelection()
    updateTouchActions()
    UserInputService.LastInputTypeChanged:Connect(updateTouchVisibility)

    local function recordTouchPosition(input)
        if input ~= heldFireInput then return end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        dragDelta += point - lastTouchPosition
        lastTouchPosition = point
    end

    local function releaseEndedTouch(input)
        if input ~= heldFireInput then return end
        local finished = input.UserInputState ~= Enum.UserInputState.Cancel
        if finished then recordTouchPosition(input) end
        -- A normal lift can arrive before the next rendered frame.
        releaseTouchFire(finished)
    end

    fire.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch or heldFireInput
            or not touchGui.Enabled
            or (workspace:GetAttribute("NeonMatchPhase") ~= "LIVE" and not PracticeMode.active(player)) then return end
        local _, humanoid = getCharacterParts()
        if not humanoid or humanoid.Health <= 0 then return end
        heldFireInput = input
        lastTouchPosition = Vector2.new(input.Position.X, input.Position.Y)
        heldStateConnection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
            if input.UserInputState == Enum.UserInputState.Cancel
                or input.UserInputState == Enum.UserInputState.End then
                releaseEndedTouch(input)
            end
        end)
        heldDeathConnection = humanoid.Died:Connect(releaseTouchFire)
        beginHeldFire(false, true)
    end)
    UserInputService.TouchMoved:Connect(recordTouchPosition)
    UserInputService.TouchEnded:Connect(releaseEndedTouch)
    applyTouchDrag = function()
        if dragDelta == Vector2.zero then return end
        local delta = dragDelta
        dragDelta = Vector2.zero
        local camera = getCamera()
        local _, humanoid = getCharacterParts()
        if combatInputBlocked() or not touchGui.Enabled
            or not camera or camera.CameraType ~= Enum.CameraType.Custom
            or not humanoid or humanoid.Health <= 0 or camera.CameraSubject ~= humanoid then return end
        local size = camera.ViewportSize
        local yaw, pitch = TouchAimPolicy.rotation(delta.X, delta.Y, math.min(size.X, size.Y),
            aimPreset, scoped and camera.FieldOfView or baseFieldOfView, baseFieldOfView)
        if scoped then
            local scale = Kit.read(player,"ADS")
            yaw, pitch = yaw*scale, pitch*scale
        end
        local look = camera.CFrame.LookVector
        local current = math.asin(math.clamp(look.Y, -1, 1))
        pitch = math.clamp(current + pitch, -TouchAimPolicy.MAX_PITCH, TouchAimPolicy.MAX_PITCH) - current
        if yaw == 0 and pitch == 0 then return end
        local position = camera.CFrame.Position
        camera.CFrame = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
            * CFrame.lookAlong(Vector3.zero, look) * CFrame.Angles(pitch, 0, 0)
    end

    aim.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then setScoped(not scoped) end
    end)
    sprint.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then setSprinting(not sprinting) end
    end)
    slide.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then requestSlide() end
    end)
    reload.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then requestReload() end
    end)
    rifle.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then equipWeapon("AssaultRifle", false, true) end
    end)
    shotgun.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then equipWeapon("Shotgun", false, true) end
    end)
    pistol.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then equipWeapon("Pistol", false, true) end
    end)
    sniper.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then equipWeapon("Sniper", false, true) end
    end)
    knife.Activated:Connect(function()
        if touchGui.Enabled and not hud:isSettingsOpen() then equipWeapon("Knife") end
    end)
end


if SurvivalPlan.ENABLED then
    for _, id in ipairs(SurvivalPlan.KIT_ORDER) do
        local weaponId = id
        local attribute = SurvivalPlan.kitAttribute(weaponId)
        if attribute then
            player:GetAttributeChangedSignal(attribute):Connect(function()
                if player:GetAttribute(attribute) == true then
                    equipWeapon(weaponId)
                elseif currentWeaponId == weaponId then
                    equipWeapon("AssaultRifle")
                end
            end)
        end
    end
    require(script:WaitForChild("SurvivalHud"))(gui,player,function()
        local order = SurvivalPlan.KIT_ORDER
        local start = table.find(order,currentWeaponId) or 0
        for offset=1,#order do
            local id = order[(start+offset-1)%#order+1]
            local attribute = SurvivalPlan.kitAttribute(id)
            if SurvivalPlan.kitAvailable(id,attribute and player:GetAttribute(attribute)) then
                equipWeapon(id)
                return
            end
        end
    end,function() return ammoByWeapon[currentWeaponId] end)
    require(script:WaitForChild("SurvivalSpectator"))(gui,player,function(watching)
        visuals:setSpectating(watching)
        hud:setSpectating(watching)
    end)
    require(script:WaitForChild("SurvivalEnemyAnimation"))()
    require(script:WaitForChild("SurvivalRescuePresentation"))(gui,player)
    require(script:WaitForChild("SurvivalEvacPresentation"))(gui,player)
    require(script:WaitForChild("SurvivalGridPresentation"))(gui,player)
    require(script:WaitForChild("SurvivalStationPreview"))(gui,player)
    require(script:WaitForChild("SurvivalAudio"))(player)
    require(script:WaitForChild("SurvivalRouteGuide"))(gui,player)
    require(script:WaitForChild("SurvivalLighting"))()
    require(script:WaitForChild("SurvivalReport"))(gui,player)
    task.spawn(require(script:WaitForChild("SurvivalModulePicker")),gui,player)
else
    require(script:WaitForChild("OperationsHub"))(hud,equipWeapon,function()
        remotes.SetPracticeRange:FireServer(not PracticeMode.active(player),PracticeMode.session(player))
    end,visuals,function() return nativeJumpButton end)
end
