local CombatMix = require(script.Parent:WaitForChild("CombatMix"))
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local occlusionRaycastParams = RaycastParams.new()
occlusionRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
occlusionRaycastParams.RespectCanCollide = true
occlusionRaycastParams.IgnoreWater = true
local occlusionRaycastIgnore = {}
local YardStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("YardStyle"))
local Objectives = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SessionObjectives"))
local OperatorFinishes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OperatorFinishes"))
local Cosmetics = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cosmetics"))
local CombatVfxProfile = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatVfxProfile"))
local TransientFxPool = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TransientFxPool"))
local AdaptiveCombatFxPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AdaptiveCombatFxPolicy"))
local ImpactMarkPool = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ImpactMarkPool"))
local WeaponFeel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponFeelProfile"))
local WeaponSway = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponSwayPolicy"))
local SurvivalViewArms = require(script.Parent.SurvivalViewArms)
local ViewmodelArmPlan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ViewmodelArmPlan"))
local WeaponDetailPlan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponDetailPlan"))
local WeaponVariantFinish = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponVariantFinish"))
local WeaponMeshPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponMeshPolicy"))
local WeaponPbrFxSockets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponPbrFxSockets"))
local WeaponMeshRefresh = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponMeshRefreshPolicy"))
local WeaponMeshSwapState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponMeshSwapState"))
local WeaponViewmodelCachePolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponViewmodelCachePolicy"))
local WeaponSwapMetrics = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponSwapMetrics"))
local WeaponMeshLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponMeshLayout"))
local WeaponAudio = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponAudioPolicy"))
local CartridgeEjection = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CartridgeEjectionPolicy"))
local ShotgunReloadVisual = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShotgunReloadVisual"))
local ViewmodelRenderPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ViewmodelRenderPolicy"))
local WeaponRenderDiagnostics = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponRenderDiagnostics"))
local WeaponPartMotionRole = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponPartMotionRole"))
local WeaponAimPose = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponAimPose"))
local WeaponFxFramePolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponFxFramePolicy"))
local ReloadAudio = require(script.Parent:WaitForChild("ReloadAudio"))
local ReloadTimeline = require(ReplicatedStorage.Shared:WaitForChild("ReloadTimeline"))
local WeaponReloadHandPlan = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponReloadHandPlan"))
local WeaponMagazinePose = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponMagazinePose"))
local WeaponReloadFinishPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponReloadFinishPolicy"))
local SniperBoltCycle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SniperBoltCycle"))
local WeaponInspectPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponInspectPolicy"))
local CharacterPartCache = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CharacterPartCache"))
local MuzzleSmokePolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MuzzleSmokePolicy"))

local function findCharacterHumanoid(character)
    return character:FindFirstChildOfClass("Humanoid")
end

local function findCharacterRoot(character)
    return character:FindFirstChild("HumanoidRootPart")
end

local WeaponVisuals = {}
WeaponVisuals.__index = WeaponVisuals

local MATERIAL_METAL = Enum.Material.Metal
local MATERIAL_SMOOTH = Enum.Material.SmoothPlastic
local MATERIAL_NEON = Enum.Material.Neon
local IMPACT_AUDIO_DISTANCE = 145
local IMPACT_AUDIO_COOLDOWN = 0.095
local IMPACT_AUDIO_VOICES = 4

local function rgb(channels)
    return Color3.fromRGB(channels[1], channels[2], channels[3])
end

local WEAPON_OFFSETS = {
	AssaultRifle = CFrame.new(0.51, -0.59, -1.37) * CFrame.Angles(math.rad(-2), math.rad(5), 0),
	Shotgun = CFrame.new(0.54, -0.62, -1.41) * CFrame.Angles(math.rad(-3), math.rad(6), 0),
	Pistol = CFrame.new(0.72, -0.58, -1.2) * CFrame.Angles(math.rad(-2), math.rad(7), math.rad(-1)),
	Sniper = CFrame.new(0.5, -0.5, -1.46) * CFrame.Angles(math.rad(-1), math.rad(4), 0),
	Knife = CFrame.new(0.7, -0.58, -1.08) * CFrame.Angles(math.rad(-18), math.rad(16), math.rad(-12)),
}

-- Use the same hand anchors for the imported and fallback builds.
local HAND_POSES = {
    AssaultRifle = {
        left = CFrame.new(-0.32, -0.31, -0.66) * CFrame.Angles(math.rad(-8), 0, 0),
        right = CFrame.new(0.07, -0.36, 0.09) * CFrame.Angles(math.rad(-10), 0, 0),
    },
    Pistol = {
        left = CFrame.new(-0.27, -0.54, 0.08) * CFrame.Angles(math.rad(-8), math.rad(12), 0),
        right = CFrame.new(0.03, -0.36, 0.18) * CFrame.Angles(math.rad(-11), 0, 0),
    },
    Shotgun = {
        left = CFrame.new(-0.29, -0.35, -0.83) * CFrame.Angles(math.rad(-8), 0, 0),
        right = CFrame.new(0.08, -0.40, 0.13) * CFrame.Angles(math.rad(-11), 0, 0),
    },
    Sniper = {
        left = CFrame.new(-0.34, -0.3, -0.58) * CFrame.Angles(math.rad(-6), math.rad(-4), math.rad(3)),
        right = CFrame.new(0.08, -0.38, 0.06) * CFrame.Angles(math.rad(-11), 0, 0),
    },
    Knife = {
        right = CFrame.new(0.02, -0.32, 0.22) * CFrame.Angles(math.rad(-21), math.rad(7), math.rad(-8)),
    },
}

local SPRINT_OFFSETS = {
	AssaultRifle = CFrame.new(0.14, -0.12, 0.17) * CFrame.Angles(math.rad(-12), math.rad(19), math.rad(6)),
	Shotgun = CFrame.new(0.14, -0.12, 0.17) * CFrame.Angles(math.rad(-12), math.rad(19), math.rad(6)),
	Pistol = CFrame.new(0.12, -0.1, 0.14) * CFrame.Angles(math.rad(-11), math.rad(16), math.rad(9)),
	Sniper = CFrame.new(0.18, -0.16, 0.16) * CFrame.Angles(math.rad(-13), math.rad(20), math.rad(7)),
	Knife = CFrame.new(0.08, -0.08, 0.06) * CFrame.Angles(math.rad(-22), math.rad(18), math.rad(18)),
}

-- One shared lookup across all shots; avoid allocating a table on each trigger.
local MUZZLE_NAMES = { Muzzle = true, MuzzleBrake = true,
    MuzzleRing = true, FlashHider = true }

local chassis = { VectorSMG = "AssaultRifle", Marksman = "AssaultRifle", Revolver = "Pistol" }
for id, base in pairs(chassis) do
    HAND_POSES[id], WEAPON_OFFSETS[id], SPRINT_OFFSETS[id] = HAND_POSES[base], WEAPON_OFFSETS[base], SPRINT_OFFSETS[base]
end

local function configurePart(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function smoothStep(value)
	value = math.clamp(value, 0, 1)
	return value * value * (3 - 2 * value)
end

function WeaponVisuals.new(WeaponConfig)
	local self = setmetatable({}, WeaponVisuals)

	self.WeaponConfig = WeaponConfig
	self.currentWeaponId = "AssaultRifle"
	self.model = nil
	self.parts = {}
    -- One briefly retained previous viewmodel, never a five-weapon arsenal.
    -- Non-rendered models are unparented and evicted on the existing LOD poll.
    self.cachedViewmodel = nil
	self.recoil = 0
	self.fireStartedAt = -math.huge
    self.shotTiltScale = 1
	self.equipStartedAt = os.clock()
	self.sprinting = false
	self.sprintBlend = 0
	self.scoped = false
    self.inspectActive = false
    self.inspectStartedAt = -math.huge
    self.aimBlend = 0
    self.aimPose = nil
    self.reloadActive = false
    self.reloadStartedAt = 0
    self.reloadEndsAt = nil
    self.reloadCueProgress = 0
    self.reloadShellCount = 1
    self.reloadBlend = 0
    self.reloadHandX = 0
    self.reloadHandY = 0
    self.reloadHandZ = 0
    self.magazineDipBlend = 0
    self.pistolOffhandAlpha = 0
    self.lastAmmoLoaded = nil
    self.reloadFinishedAt = -math.huge
    self.lastViewmodelHidden = nil
    self.stepPhase = 0
    self.stepBlend = 0
    self.lastCameraPosition = nil
    self.lastCameraCFrame = nil
	self.sway = Vector2.new(0, 0)
	self.random = Random.new()
    self.impactMarks = {}
    self.impactSoundVoices = {}
    self.lastImpactSoundAt = -math.huge
    self.impactSoundIndex = 0
    -- Once all pooled marks expire, stop the 8 Hz full-pool scan entirely.
    -- New confirmed impacts reactivate the scanner without a new task.
    self.hasActiveImpactMarks = false
    self.nextImpactMarkUpdateAt = 0
    self.transientParts = {}
    -- Android transient VFX budget tracks sustained frame times only;
    -- no additional render loop or changes to player quality settings.
    self.adaptiveCombatFx = AdaptiveCombatFxPolicy.new()
    self.adaptiveCombatFxCap = nil
    -- Track only live slots: pooled Parts persist, but inactive slots must
    -- not be visited by every RenderStepped after the first firefight.
    self.activeTransientIndices = {}
    -- Strictly opt-in client-side metrics for the owner/Studio PERF panel.
    -- Ordinary players never take per-frame CPU timestamps or scan FX.
    self.privatePerfEnabled = Players.LocalPlayer:GetAttribute("IronYardPrivatePerfActive") == true
    self.privatePerfWindow = WeaponRenderDiagnostics.new()
    self.privatePerfConnection = Players.LocalPlayer:GetAttributeChangedSignal(
        "IronYardPrivatePerfActive"):Connect(function()
            self.privatePerfEnabled = Players.LocalPlayer:GetAttribute(
                "IronYardPrivatePerfActive") == true
            WeaponRenderDiagnostics.clear(self.privatePerfWindow)
        end)
    -- A bounded list of remote emitters only. The local weapon's feedback
    -- has absolute priority and does not consume these slots.
    self.remoteSoundEmitters = {}
    -- Bounded local shot voice pool: fixed Parts/Sounds reused across fire.
    self.localAudioVoices = {}
    self.muzzleSmoke = MuzzleSmokePolicy.new()
    self.characterParts = CharacterPartCache.new()
    self.cartridgeShots = {}
    self.pendingCartridge = nil
    self.pendingLocalFlashAt = nil
    self.detailTier = nil
    self.currentWeaponImported = false
    self.activeCrewView = nil
    self.activeMeshLod = nil
    self.nextWeaponMeshCheck = 0
    -- Update visible detail immediately on graphics setting changes, without
    -- resetting reload state, recoil, camera aim or the equipped weapon.
    self.detailPresetConnection = Players.LocalPlayer:GetAttributeChangedSignal(
        "IronYardGraphicsPreset"):Connect(function()
            self:_syncDetailTier()
        end)
    -- Server-authored rank only affects the cosmetic local viewmodel.
    self.finishConnection = Players.LocalPlayer:GetAttributeChangedSignal(
        "IronYardProgressLevel"):Connect(function()
            self:_applyCareerFinish()
        end)
    Players.LocalPlayer:GetAttributeChangedSignal("KitFinish"):Connect(function()
        self:_applyCareerFinish()
    end)
    for _,id in ipairs(WeaponConfig.All) do
        Players.LocalPlayer:GetAttributeChangedSignal("KitSkin"..id):Connect(function()
            if self.currentWeaponId == id then self:_applyCareerFinish() end
        end)
        Players.LocalPlayer:GetAttributeChangedSignal("RecordMaster"..id):Connect(function()
            if self.currentWeaponId==id then self:_applyCareerFinish() end
        end)
    end
    Players.LocalPlayer:GetAttributeChangedSignal("IronYardFinishPreference"):Connect(function()
        self:_applyCareerFinish()
    end)
    Players.LocalPlayer:GetAttributeChangedSignal(Objectives.UNLOCKED_ATTRIBUTE):Connect(function()
        self:_applyCareerFinish()
    end)
    Players.LocalPlayer:GetAttributeChangedSignal("IronYardWrap"):Connect(function()
        self:_applyCareerFinish()
    end)
    Players.LocalPlayer:GetAttributeChangedSignal("IronYardCharm"):Connect(function()
        self:_applyCareerFinish()
    end)
	-- Draw after the native camera AND our local camera tilt/FOV pass.
    -- A naked RenderStepped connection has no guaranteed order vs Camera.
    RunService:BindToRenderStep("IronYardWeaponViewmodel",
        Enum.RenderPriority.Camera.Value + 2, function(deltaTime)
        self:_render(deltaTime)
    end)

	return self
end

function WeaponVisuals:_addPart(model, className, name, size, color, offset, material, transparency, shape)
	local part = Instance.new(className)
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or MATERIAL_SMOOTH
	part.Transparency = transparency or 0

	if shape and part:IsA("Part") then
		part.Shape = shape
	end

	configurePart(part)
	part.Parent = model
	table.insert(self.parts, {
		part = part,
		offset = offset,
		baseTransparency = part.Transparency,
        baseColor = color,
        motionRole = WeaponPartMotionRole.classify(self.currentWeaponId, name),
	})

	return part
end

-- Device-specific cosmetic detail is created on equip and updated only
-- when the graphics preset changes. Existing pieces survive tier switches.
function WeaponVisuals:_addDetailGeometry(model, weaponId)
    local preset = Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset")
    local touch = UserInputService.TouchEnabled
    local plans = WeaponDetailPlan.get(weaponId, preset, touch)
    if not plans then return end
    local existing = {}
    for _, entry in ipairs(self.parts) do
        if entry.isDetail then existing[entry.part.Name] = true end
    end
    for _, spec in ipairs(plans) do
        if not existing[spec.name] then
            local className = spec.shape == "Wedge" and "WedgePart" or "Part"
            local shape = spec.shape ~= "Wedge" and Enum.PartType[spec.shape] or nil
            local pos, ang = spec.position, spec.angles
            local offset = CFrame.new(pos[1],pos[2],pos[3])
                * CFrame.Angles(math.rad(ang[1]),math.rad(ang[2]),math.rad(ang[3]))
            self:_addPart(model, className, spec.name,
                Vector3.new(spec.size[1],spec.size[2],spec.size[3]),
                rgb(spec.color), offset,
                spec.finish == "dark" and MATERIAL_SMOOTH or MATERIAL_METAL,
                nil, shape)
            local added = self.parts[#self.parts]
            added.finishRole = spec.finish
            added.isDetail = true
            -- An in-match graphics upgrade must not leak parts into the
            -- sniper optical sight while the rest of the model is hidden.
            added.part.Transparency = ViewmodelRenderPolicy.transparency(
                added.baseTransparency, self.lastViewmodelHidden == true)
        end
    end
    self.detailTier = WeaponDetailPlan.tier(preset, touch)
end

function WeaponVisuals:_syncDetailTier()
    if not self.model or self.currentWeaponImported
        or not WeaponDetailPlan.get(self.currentWeaponId,
            Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
            UserInputService.TouchEnabled) then
        return
    end
    local preset = Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset")
    local touch = UserInputService.TouchEnabled
    local newTier = WeaponDetailPlan.tier(preset, touch)
    if newTier == self.detailTier then return end
    local allowed = {}
    for _, spec in ipairs(WeaponDetailPlan.get(self.currentWeaponId, preset, touch)) do
        allowed[spec.name] = true
    end
    for i = #self.parts, 1, -1 do
        local entry = self.parts[i]
        if entry.isDetail and not allowed[entry.part.Name] then
            entry.part:Destroy()
            table.remove(self.parts, i)
        end
    end
    self:_addDetailGeometry(self.model, self.currentWeaponId)
    self:_applyCareerFinish()
end

-- Rank-gated finishes recolor only first-person visual Parts, not weapons
-- or armor collision. Applying on level change does not rebuild an active gun.
function WeaponVisuals:_applyCareerFinish()
    if not self.model then return end
    local player = Players.LocalPlayer
    local level = player:GetAttribute("IronYardProgressLevel")
    local finish = OperatorFinishes.equipped(level, player:GetAttribute("IronYardFinishPreference"),
        player:GetAttribute(Objectives.UNLOCKED_ATTRIBUTE))
    local accent, metal = rgb(finish.accent), rgb(finish.metal)
    local kills = player:GetAttribute("RecordMaster"..self.currentWeaponId) or 0
    local choice = player:GetAttribute("KitSkin"..self.currentWeaponId) or 0
    local tier = YardStyle.finish(choice == 0 and kills or math.min(choice, kills))
    if tier and (choice > 0 or player:GetAttribute("KitFinish") ~= "Standard") then
        accent = Color3.fromRGB(tier[4],tier[5],tier[6])
    end
    local wrap = Cosmetics.get(player:GetAttribute("IronYardWrap"))
    if wrap and wrap.slot == "Wrap" and not Cosmetics.isDefault(wrap.id) and wrap.colors then
        local c = wrap.colors
        metal = Color3.fromRGB(c[2][1], c[2][2], c[2][3])
        accent = Color3.fromRGB(c[3][1], c[3][2], c[3][3])
    end
    local fabric, glove = rgb(finish.fabric), rgb(finish.glove)
    local armColors = {
        fabric = fabric,
        cuff = fabric:Lerp(glove, 0.43),
        glove = glove,
        finger = glove:Lerp(Color3.fromRGB(19, 23, 23), 0.40),
        guard = glove:Lerp(metal, 0.48),
        webbing = fabric:Lerp(accent, 0.67),
        tab = accent,
    }
    local accents = {
        Handguard=true, StockPad=true, RecoilPad=true, PumpAction=true,
        PumpGrooveA=true, PumpGrooveB=true, ScopeFront=true, ForeRail=true,
        ChargingHandle=true, MuzzleRing=true, Guard=true, ShellCarrier=true,
        GripPanelLeft=true, BoltHandleKnob=true, ScopeEyepiece=true,
    }
    local panels = {
        Receiver=true, Slide=true, Frame=true, Bolt=true, UpperRail=true,
        Barrel=true, TubeMagazine=true, BladeSpine=true, ScopeBody=true,
        MuzzleBrake=true, ReceiverDeflector=true, BoltHandle=true,
        GasBlock=true, ScopeRingFront=true, ScopeRingRear=true,
    }
    for _, entry in ipairs(self.parts) do
        if WeaponMeshPolicy.canRetint(entry) then
            if not entry.charm then
                local name = entry.part.Name
                local color = entry.baseColor
                if entry.armFinish then
                    color = armColors[entry.armFinish]
                elseif entry.finishRole == "accent" then
                    color = accent
                elseif entry.finishRole == "panel" then
                    color = entry.baseColor:Lerp(metal, 0.62)
                elseif entry.finishRole == "dark" then
                    color = entry.baseColor
                elseif accents[name] then
                    color = accent
                elseif panels[name] then
                    color = entry.baseColor:Lerp(metal, 0.78)
                end
                entry.part.Color = color
            end
        end
    end
    self:_applyCharm()
    self.model:SetAttribute("IronYardCareerFinish", finish.name)
end

function WeaponVisuals:_applyCharm()
    if not self.model then return end
    for i = #self.parts, 1, -1 do
        local entry = self.parts[i]
        if entry.charm then
            entry.part:Destroy()
            table.remove(self.parts, i)
        end
    end
    local item = Cosmetics.get(Players.LocalPlayer:GetAttribute("IronYardCharm"))
    if not item or item.slot ~= "Charm" or Cosmetics.isDefault(item.id) then return end
    local c = item.colors
    local part = self:_addPart(self.model, "Part", "Charm", Vector3.new(0.10, 0.16, 0.05),
        Color3.fromRGB(c[1], c[2], c[3]), CFrame.new(0.10, -0.24, 0.10), MATERIAL_METAL)
    self.parts[#self.parts].charm = true
end

local ARM_MATERIALS = {
    fabric = Enum.Material.Fabric, cuff = Enum.Material.Fabric,
    glove = Enum.Material.Leather, finger = Enum.Material.Leather,
    guard = Enum.Material.SmoothPlastic, webbing = Enum.Material.Fabric,
    tab = Enum.Material.Fabric,
}

-- Pieces are cosmetic, created only at equip and rendered in the existing
-- viewmodel pass. A hand stores offsets relative to its own grip anchor.
function WeaponVisuals:_addArms(model, weaponId)
    local hands = HAND_POSES[weaponId]
    local source, pair = SurvivalViewArms.get()
    if pair then
        local right = pair.Right.model:Clone()
        local left = hands.left and pair.Left.model:Clone()
        if right and (not hands.left or left) then
            local function install(side, part, pose)
                local handOffset = pair[side].offset
                part.Name = side .. "TerminalGlove"
                part.Size *= SurvivalViewArms.SCALE
                configurePart(part)
                local camera = workspace.CurrentCamera
                local offset = pose*handOffset
                if camera then part.CFrame=camera.CFrame*WEAPON_OFFSETS[weaponId]*offset end
                -- The pistol's support hand is only visible during reload.
                local hidden = side == "Left" and weaponId == "Pistol"
                part.Transparency = hidden and 1 or 0
                table.insert(self.parts, {
                    part=part, offset=offset, handOffset=handOffset,
                    baseTransparency=0, baseColor=part.Color, isPbrMesh=true,
                    motionRole=WeaponPartMotionRole.classify(weaponId,part.Name),
                })
                part.Parent=model
            end
            install("Right",right,hands.right)
            if left then install("Left",left,hands.left) end
            self.activeCrewView=source
            model:SetAttribute("TZViewArms","MOUNTED")
            return
        end
        if right then right:Destroy() end
        if left then left:Destroy() end
    end
    self.activeCrewView=nil
    model:SetAttribute("TZViewArms","NATIVE_FALLBACK")
    local baseColor = Color3.fromRGB(52, 61, 53)
    local function createArm(side, pose, left)
        for _, piece in ipairs(ViewmodelArmPlan.pieces) do
            local x, y, z, rx, ry, rz = ViewmodelArmPlan.pose(piece, left)
            local localPose = CFrame.new(x, y, z)
                * CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
            self:_addPart(model, "Part", side .. piece.name,
                Vector3.new(piece.size[1], piece.size[2], piece.size[3]),
                baseColor, pose * localPose, ARM_MATERIALS[piece.finish],
                nil, Enum.PartType[piece.shape])
            local entry = self.parts[#self.parts]
            entry.armFinish = piece.finish
            entry.handOffset = localPose
        end
    end
    createArm("Right", hands.right, false)
    if hands.left then createArm("Left", hands.left, true) end
end

function WeaponVisuals:_clearModel()
	if self.model then
		self.model:Destroy()
	end

	self.model = nil
	table.clear(self.parts)
    self.lastViewmodelHidden = nil
    self.detailTier = nil
end

function WeaponVisuals:_createPistol(model)
	self:_addArms(model, "Pistol")
	self:_addPart(model, "Part", "Grip", Vector3.new(0.24, 0.62, 0.24), Color3.fromRGB(24, 27, 34), CFrame.new(0, -0.29, 0.07) * CFrame.Angles(math.rad(-14), 0, 0), MATERIAL_SMOOTH)
	self:_addPart(model, "Part", "GripPanelLeft", Vector3.new(0.03, 0.46, 0.18), Color3.fromRGB(50, 57, 70), CFrame.new(-0.135, -0.3, 0.07) * CFrame.Angles(math.rad(-14), 0, 0), MATERIAL_SMOOTH)
    -- The sidearm now has a distinct magazine and baseplate that animate
    -- through the existing server-confirmed reload pose, without physics.
    self:_addPart(model, "Part", "Magazine", Vector3.new(0.17, 0.46, 0.16),
        Color3.fromRGB(45, 50, 58),
        CFrame.new(0, -0.49, 0.13) * CFrame.Angles(math.rad(-14), 0, 0),
        MATERIAL_METAL)
    self:_addPart(model, "Part", "MagazineBase", Vector3.new(0.22, 0.09, 0.20),
        Color3.fromRGB(85, 91, 100),
        CFrame.new(0, -0.73, 0.17) * CFrame.Angles(math.rad(-14), 0, 0),
        MATERIAL_METAL)
	self:_addPart(model, "Part", "Frame", Vector3.new(0.38, 0.24, 0.82), Color3.fromRGB(36, 41, 50), CFrame.new(0, 0, -0.2), MATERIAL_METAL)
	self:_addPart(model, "Part", "Slide", Vector3.new(0.43, 0.18, 0.9), Color3.fromRGB(78, 88, 102), CFrame.new(0, 0.17, -0.25), MATERIAL_METAL)
	self:_addPart(model, "Part", "EjectionPort", Vector3.new(0.2, 0.025, 0.18), Color3.fromRGB(14, 16, 20), CFrame.new(0.07, 0.272, -0.32), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "Extractor", Vector3.new(0.035, 0.032, 0.14),
        Color3.fromRGB(139, 145, 149), CFrame.new(0.17, 0.28, -0.33),
        MATERIAL_METAL)
	self:_addPart(model, "Part", "Barrel", Vector3.new(0.15, 0.15, 0.54), Color3.fromRGB(16, 19, 24), CFrame.new(0, 0.16, -0.77), MATERIAL_METAL)
	self:_addPart(model, "Part", "Muzzle", Vector3.new(0.2, 0.2, 0.08), Color3.fromRGB(8, 10, 13), CFrame.new(0, 0.16, -1.06), MATERIAL_METAL)
	self:_addPart(model, "Part", "TriggerGuard", Vector3.new(0.32, 0.05, 0.24), Color3.fromRGB(22, 25, 31), CFrame.new(0, -0.18, -0.2), MATERIAL_METAL)
	self:_addPart(model, "Part", "FrontSight", Vector3.new(0.08, 0.08, 0.06), Color3.fromRGB(210, 204, 183), CFrame.new(0, 0.3, -0.7), MATERIAL_METAL)
	self:_addPart(model, "Part", "RearSight", Vector3.new(0.16, 0.06, 0.05), Color3.fromRGB(220, 230, 242), CFrame.new(0, 0.3, 0.1), MATERIAL_SMOOTH)
    self:_addDetailGeometry(model, "Pistol")
end

function WeaponVisuals:_createSniper(model)
	self:_addArms(model, "Sniper")
	self:_addPart(model, "Part", "Stock", Vector3.new(0.34, 0.3, 0.9), Color3.fromRGB(30, 36, 43), CFrame.new(0, -0.08, 0.42), MATERIAL_SMOOTH)
	self:_addPart(model, "Part", "CheekRest", Vector3.new(0.28, 0.12, 0.42), Color3.fromRGB(43, 51, 62), CFrame.new(0, 0.14, 0.42), MATERIAL_SMOOTH)
	self:_addPart(model, "Part", "Receiver", Vector3.new(0.36, 0.25, 0.95), Color3.fromRGB(58, 67, 78), CFrame.new(0, 0.02, -0.34), MATERIAL_METAL)
	self:_addPart(model, "Part", "Bolt", Vector3.new(0.1, 0.1, 0.32), Color3.fromRGB(115, 126, 140), CFrame.new(0.25, 0.1, -0.22), MATERIAL_METAL)
	self:_addPart(model, "Part", "Barrel", Vector3.new(0.12, 0.12, 1.68), Color3.fromRGB(18, 22, 27), CFrame.new(0, 0.03, -1.47), MATERIAL_METAL)
	self:_addPart(model, "Part", "MuzzleBrake", Vector3.new(0.28, 0.18, 0.18), Color3.fromRGB(29, 34, 40), CFrame.new(0, 0.03, -2.35), MATERIAL_METAL)
	self:_addPart(model, "Part", "Grip", Vector3.new(0.23, 0.54, 0.21), Color3.fromRGB(25, 29, 35), CFrame.new(0.02, -0.36, -0.02) * CFrame.Angles(math.rad(-10), 0, 0), MATERIAL_SMOOTH)
    -- Rounded optical tube and lens instead of the original stacked cubes.
    local scopeAxis = CFrame.Angles(math.pi / 2, 0, 0)
    self:_addPart(model, "Part", "ScopeBody", Vector3.new(0.30, 0.78, 0.30), Color3.fromRGB(18, 23, 30), CFrame.new(0, 0.32, -0.38) * scopeAxis, MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "ScopeFront", Vector3.new(0.38, 0.16, 0.38), Color3.fromRGB(18, 23, 30), CFrame.new(0, 0.32, -0.83) * scopeAxis, MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "ScopeLens", Vector3.new(0.28, 0.04, 0.28), Color3.fromRGB(81, 112, 127), CFrame.new(0, 0.32, -0.94) * scopeAxis, MATERIAL_SMOOTH, 0.25, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "ScopeAdjustmentTurret", Vector3.new(0.14, 0.18, 0.14), Color3.fromRGB(63, 72, 76), CFrame.new(0, 0.57, -0.37), MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "ScopeAdjustmentCap", Vector3.new(0.17, 0.035, 0.17), Color3.fromRGB(30, 35, 38), CFrame.new(0, 0.68, -0.37), MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    -- Distinct round scope bands, ocular assembly and real bolt handle.
    -- These five mechanical pieces inherit the same single viewmodel root.
    self:_addPart(model, "Part", "ScopeRingFront",
        Vector3.new(0.35, 0.055, 0.35), Color3.fromRGB(88, 94, 102),
        CFrame.new(0, 0.32, -0.65) * scopeAxis,
        MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "ScopeRingRear",
        Vector3.new(0.35, 0.055, 0.35), Color3.fromRGB(88, 94, 102),
        CFrame.new(0, 0.32, -0.12) * scopeAxis,
        MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "ScopeEyepiece",
        Vector3.new(0.33, 0.12, 0.33), Color3.fromRGB(41, 47, 54),
        CFrame.new(0, 0.32, 0.09) * scopeAxis,
        MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "BoltHandle",
        Vector3.new(0.25, 0.065, 0.09), Color3.fromRGB(136, 141, 147),
        CFrame.new(0.38, 0.10, -0.22), MATERIAL_METAL)
    self:_addPart(model, "Part", "BoltHandleKnob",
        Vector3.new(0.15, 0.15, 0.15), Color3.fromRGB(48, 54, 59),
        CFrame.new(0.54, 0.10, -0.22), MATERIAL_SMOOTH,
        nil, Enum.PartType.Ball)
	self:_addPart(model, "Part", "ForeRail", Vector3.new(0.42, 0.08, 0.78), Color3.fromRGB(36, 42, 50), CFrame.new(0, -0.12, -0.86), MATERIAL_METAL)
    -- The casing must leave the breech, not the animated Bolt's pivot.
    self:_addPart(model, "Part", "SniperEjectionPort",
        Vector3.new(0.02, 0.02, 0.02), Color3.fromRGB(25, 25, 25),
        CFrame.new(0.27, 0.12, -0.22), MATERIAL_SMOOTH, 1)
    self:_addDetailGeometry(model, "Sniper")
end

-- Original procedural firearm meshes; no third-party asset IDs or imported weapons.
function WeaponVisuals:_createAssaultRifle(model)
    local charcoal = Color3.fromRGB(38, 44, 42)
    local graphite = Color3.fromRGB(65, 74, 71)
    local olive = Color3.fromRGB(111, 121, 88)
    local steel = Color3.fromRGB(126, 132, 119)
    self:_addArms(model, "AssaultRifle")
    self:_addPart(model, "Part", "Receiver", Vector3.new(0.42, 0.31, 1.25), graphite, CFrame.new(0, 0, -0.36), MATERIAL_METAL)
    self:_addPart(model, "Part", "UpperRail", Vector3.new(0.28, 0.08, 1.20), charcoal, CFrame.new(0, 0.20, -0.44), MATERIAL_METAL)
    self:_addPart(model, "Part", "EjectionPort", Vector3.new(0.025, 0.09, 0.34), charcoal, CFrame.new(0.222, 0.09, -0.27), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "Stock", Vector3.new(0.32, 0.24, 0.78), charcoal, CFrame.new(0, -0.03, 0.64), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "StockPad", Vector3.new(0.38, 0.40, 0.10), olive, CFrame.new(0, -0.06, 1.03), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "PistolGrip", Vector3.new(0.26, 0.58, 0.28), charcoal,
        CFrame.new(0, -0.41, 0.05) * CFrame.Angles(math.rad(-14), 0, 0), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "Magazine", Vector3.new(0.28, 0.61, 0.29), charcoal,
        CFrame.new(0, -0.46, -0.48) * CFrame.Angles(math.rad(-11), 0, 0), MATERIAL_METAL)
    self:_addPart(model, "Part", "Handguard", Vector3.new(0.49, 0.33, 0.93), olive, CFrame.new(0, -0.015, -1.32), MATERIAL_METAL)
    self:_addPart(model, "Part", "HandguardInset", Vector3.new(0.50, 0.14, 0.42), charcoal, CFrame.new(0, -0.02, -1.39), MATERIAL_METAL)
    self:_addPart(model, "Part", "Barrel", Vector3.new(0.17, 0.17, 0.89), steel, CFrame.new(0, 0.03, -2.06), MATERIAL_METAL)
    self:_addPart(model, "Part", "FlashHider", Vector3.new(0.22, 0.20, 0.24), charcoal, CFrame.new(0, 0.03, -2.61), MATERIAL_METAL)
    self:_addPart(model, "Part", "FrontSight", Vector3.new(0.13, 0.23, 0.11), charcoal, CFrame.new(0, 0.30, -1.91), MATERIAL_METAL)
    self:_addPart(model, "Part", "RearSight", Vector3.new(0.13, 0.19, 0.14), charcoal, CFrame.new(0, 0.32, -0.05), MATERIAL_METAL)
    self:_addPart(model, "Part", "ChargingHandle", Vector3.new(0.25, 0.09, 0.18), steel, CFrame.new(0, 0.20, 0.18), MATERIAL_METAL)
    -- Tapered ejection deflector, rotating safety dial and gas block turn
    -- the flat receiver into recognizable industrial firearm geometry.
    self:_addPart(model, "WedgePart", "ReceiverDeflector",
        Vector3.new(0.09, 0.14, 0.16), steel,
        CFrame.new(0.275, 0.08, -0.12) * CFrame.Angles(0, math.pi, 0),
        MATERIAL_METAL)
    self:_addPart(model, "Part", "SelectorDial",
        Vector3.new(0.04, 0.13, 0.13), charcoal,
        CFrame.new(0.24, -0.07, 0.025),
        MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "GasBlock",
        Vector3.new(0.19, 0.20, 0.25), steel,
        CFrame.new(0, 0.14, -1.92), MATERIAL_METAL)
    -- Six recessed ventilation cuts align with the existing handguard.
    -- This surface detail is fixed at equip, not allocated on firing.
    for i = 1, 3 do
        local z = -1.06 - (i - 1) * 0.24
        self:_addPart(model, "Part", "VentLeft" .. i,
            Vector3.new(0.014, 0.09, 0.13), charcoal,
            CFrame.new(-0.257, 0.03, z), MATERIAL_SMOOTH)
        self:_addPart(model, "Part", "VentRight" .. i,
            Vector3.new(0.014, 0.09, 0.13), charcoal,
            CFrame.new(0.257, 0.03, z), MATERIAL_SMOOTH)
    end
    -- Raised rail teeth break the silhouette without adding an optic
    -- obstruction to the rear iron-sight / ADS camera axis.
    for i = 1, 3 do
        self:_addPart(model, "Part", "RailTooth" .. i,
            Vector3.new(0.29, 0.025, 0.045), steel,
            CFrame.new(0, 0.253, -0.27 - (i - 1) * 0.32), MATERIAL_METAL)
    end
    self:_addPart(model,"Part","BoltInset",Vector3.new(0.018,0.052,0.19),steel,
        CFrame.new(0.238,0.09,-0.295),MATERIAL_METAL)
    for _,side in ipairs({-1,1}) do
        self:_addPart(model,"Part","ReceiverStripe",Vector3.new(0.012,0.045,0.34),Color3.fromRGB(62,202,192),
            CFrame.new(side*0.215,-0.06,-0.66),MATERIAL_METAL)
        self:_addPart(model,"Part","SightWing",Vector3.new(0.038,0.137,0.12),graphite,
            CFrame.new(side*0.105,0.29,-1.91),MATERIAL_METAL)
    end
    self:_addDetailGeometry(model, "AssaultRifle")
end

function WeaponVisuals:_createShotgun(model)
    local sand = Color3.fromRGB(178, 161, 128)
    local charcoal = Color3.fromRGB(38, 42, 40)
    local steel = Color3.fromRGB(89, 99, 97)
    self:_addArms(model, "Shotgun")
    self:_addPart(model, "Part", "Receiver", Vector3.new(0.50, 0.33, 1.05), steel, CFrame.new(0, 0, -0.17), MATERIAL_METAL)
    self:_addPart(model, "Part", "Stock", Vector3.new(0.36, 0.33, 1.00), charcoal, CFrame.new(0, -0.11, 0.83), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "RecoilPad", Vector3.new(0.38, 0.46, 0.12), sand, CFrame.new(0, -0.14, 1.34), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "Grip", Vector3.new(0.26, 0.48, 0.26), charcoal, CFrame.new(0, -0.38, 0.23) * CFrame.Angles(math.rad(-14), 0, 0), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "PumpAction", Vector3.new(0.55, 0.32, 0.79), sand, CFrame.new(0, -0.10, -1.11), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "PumpGrooveA", Vector3.new(0.56, 0.06, 0.12), charcoal, CFrame.new(0, -0.09, -1.02), MATERIAL_METAL)
    self:_addPart(model, "Part", "PumpGrooveB", Vector3.new(0.56, 0.06, 0.12), charcoal, CFrame.new(0, -0.09, -1.28), MATERIAL_METAL)
    self:_addPart(model, "Part", "Barrel", Vector3.new(0.23, 0.23, 1.52), charcoal, CFrame.new(0, 0.10, -1.52), MATERIAL_METAL)
    self:_addPart(model, "Part", "TubeMagazine", Vector3.new(0.19, 0.19, 1.41), steel, CFrame.new(0, -0.18, -1.43), MATERIAL_METAL)
    self:_addPart(model, "Part", "MuzzleRing", Vector3.new(0.31, 0.31, 0.12), charcoal, CFrame.new(0, 0.10, -2.31), MATERIAL_METAL)
    self:_addPart(model, "Part", "ShellCarrier", Vector3.new(0.08, 0.21, 0.43), sand, CFrame.new(-0.30, 0.02, -0.10), MATERIAL_SMOOTH)
    -- Two visible crimson 12-gauge shells with independent brass heads.
    -- Fixed local viewmodel Parts; there is no per-round allocation.
    local shellAxis = CFrame.Angles(math.pi / 2, 0, 0)
    for i = 1, 2 do
        local z = -0.23 + (i - 1) * 0.22
        self:_addPart(model, "Part", "CarrierShellBody" .. i,
            Vector3.new(0.12, 0.18, 0.12), Color3.fromRGB(142, 46, 35),
            CFrame.new(-0.36, 0.02, z) * shellAxis,
            MATERIAL_SMOOTH, nil, Enum.PartType.Cylinder)
        self:_addPart(model, "Part", "CarrierShellBrass" .. i,
            Vector3.new(0.125, 0.052, 0.125), Color3.fromRGB(195, 154, 87),
            CFrame.new(-0.36, 0.02, z + 0.104) * shellAxis,
            MATERIAL_METAL, nil, Enum.PartType.Cylinder)
    end
    -- A real mechanical port also becomes the casing ejection anchor.
    self:_addPart(model, "Part", "ShotgunEjectionPort",
        Vector3.new(0.027, 0.12, 0.28), Color3.fromRGB(14, 17, 17),
        CFrame.new(0.264, 0.085, -0.18), MATERIAL_SMOOTH)
    self:_addPart(model, "Part", "ShotgunLoadingPort",
        Vector3.new(0.25, 0.018, 0.33), Color3.fromRGB(17, 20, 21),
        CFrame.new(0, -0.181, -0.06), MATERIAL_SMOOTH)
    -- Server Ammo feedback alone enables this held/inserted cartridge.
    -- Its initial transparency of 1 keeps it absent outside reload.
    self:_addPart(model, "Part", "LoadingShellBody",
        Vector3.new(0.13, 0.23, 0.13), Color3.fromRGB(166, 46, 37),
        CFrame.new(-0.35, -0.29, 0.24) * shellAxis,
        MATERIAL_SMOOTH, 1, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "LoadingShellBrass",
        Vector3.new(0.138, 0.055, 0.138), Color3.fromRGB(205, 171, 96),
        CFrame.new(-0.35, -0.29, 0.38) * shellAxis,
        MATERIAL_METAL, 1, Enum.PartType.Cylinder)
    self:_addPart(model, "Part", "Sight", Vector3.new(0.09, 0.13, 0.10), sand, CFrame.new(0, 0.25, -2.12), MATERIAL_METAL)
    self:_addPart(model, "Part", "RearSight", Vector3.new(0.19, 0.09, 0.14), charcoal, CFrame.new(0, 0.24, -0.28), MATERIAL_METAL)
    self:_addDetailGeometry(model, "Shotgun")
end

function WeaponVisuals:_createKnife(model)
	self:_addArms(model, "Knife")
	self:_addPart(model, "Part", "Handle", Vector3.new(0.2, 0.2, 0.7), Color3.fromRGB(28, 32, 39), CFrame.new(0, -0.04, 0.16), MATERIAL_SMOOTH)
	self:_addPart(model, "Part", "HandleWrapA", Vector3.new(0.23, 0.03, 0.12), Color3.fromRGB(88, 96, 110), CFrame.new(0, 0.11, 0.26), MATERIAL_SMOOTH)
	self:_addPart(model, "Part", "HandleWrapB", Vector3.new(0.23, 0.03, 0.12), Color3.fromRGB(88, 96, 110), CFrame.new(0, -0.13, 0.04), MATERIAL_SMOOTH)
	self:_addPart(model, "WedgePart", "Blade", Vector3.new(0.34, 0.08, 0.92), Color3.fromRGB(218, 225, 235), CFrame.new(0, 0.02, -0.6) * CFrame.Angles(0, math.rad(180), 0), MATERIAL_METAL)
	self:_addPart(model, "Part", "BladeSpine", Vector3.new(0.08, 0.04, 0.74), Color3.fromRGB(182, 189, 184), CFrame.new(0, 0.07, -0.58), MATERIAL_METAL, 0.25)
	self:_addPart(model, "Part", "Guard", Vector3.new(0.5, 0.08, 0.1), Color3.fromRGB(76, 83, 94), CFrame.new(0, 0, -0.18), MATERIAL_METAL)
    self:_addDetailGeometry(model, "Knife")
end

-- Load ONLY owner-installed PBR MeshParts from the replicated Studio kit.
-- Nothing is downloaded or script-executed, and the original Part gun stays
-- usable if the imported model, permissions or SurfaceAppearance are incomplete.
-- A single validated source selector is shared by initial equipping and
-- deferred LOD refresh. Incomplete server replication must never hide a gun.
function WeaponVisuals:_getImportedWeapon(weaponId, lod)
    -- The VX-9 pilot can be installed and inspected in Studio. Keep the
    -- live asset registry on the approved production set until engine QA.
    if weaponId == "VectorSMG" and not RunService:IsStudio() then return nil end
    local templates = ReplicatedStorage:FindFirstChild("IronYardWeaponTemplates")
    local category = templates and templates:FindFirstChild(weaponId)
    if not category then return nil end
    local template = category:FindFirstChild(lod)
    if not template or not template:IsA("Model")
        or template:GetAttribute("IronYardStudioApproved") ~= true then
        return nil
    end
    local origin = template:FindFirstChild("WeaponOrigin")
    if not origin or not origin:IsA("BasePart") then return nil end
    local required = WeaponMeshPolicy.Required[weaponId]
    if not required then return nil end
    -- glTF Model hierarchy can split one authored component into several
    -- MeshParts with distinct PBR material maps. Validate all primitives.
    local selected = WeaponMeshLayout.collect(template, required, function(part)
        if not part:IsA("MeshPart") or part.MeshId == ""
            or part.Size.Magnitude < 0.03 or part.Size.Magnitude > 10 then
            return false
        end
        local appearance = part:FindFirstChildOfClass("SurfaceAppearance")
        return appearance ~= nil and WeaponMeshPolicy.mapsReady({
            ColorMap=appearance.ColorMap, NormalMap=appearance.NormalMap,
            RoughnessMap=appearance.RoughnessMap,
            MetalnessMap=appearance.MetalnessMap,
        })
    end, WeaponMeshPolicy.Optional[weaponId])
    if not selected then return nil end
    return origin, selected
end

function WeaponVisuals:_selectImportedWeapon(weaponId, wantedLod)
    local origin, selected = self:_getImportedWeapon(weaponId, wantedLod)
    if origin then return origin, selected, wantedLod end
    local alternate = WeaponMeshPolicy.alternateLod(wantedLod)
    if not alternate then return nil end
    origin, selected = self:_getImportedWeapon(weaponId, alternate)
    if origin then return origin, selected, alternate end
    return nil
end

function WeaponVisuals:_createImportedWeapon(model, weaponId)
    local wantedLod = WeaponMeshPolicy.lod(
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled)
    local origin, selected, lod = self:_selectImportedWeapon(weaponId, wantedLod)
    if not origin then return false end
    self:_addArms(model, weaponId)
    for _, componentName in ipairs(WeaponMeshPolicy.components(weaponId)) do
      if selected[componentName] then
       for _, sourcePart in ipairs(selected[componentName]) do
        local clone = sourcePart:Clone()
        local appearance = clone:FindFirstChildOfClass("SurfaceAppearance")
        for _, descendant in ipairs(clone:GetDescendants()) do
            if descendant ~= appearance or descendant.Parent ~= clone then
                descendant:Destroy()
            end
        end
        configurePart(clone)
        -- Reuse the existing one-pass mechanical animation by matching
        -- the names the renderer already understands; static shells never move.
        clone.Name = WeaponMeshPolicy.runtimeName(componentName)
        clone.Parent = model
        table.insert(self.parts, {
            part=clone,
            offset=origin.CFrame:ToObjectSpace(sourcePart.CFrame),
            baseTransparency=clone.Transparency,
            baseColor=clone.Color,
            motionRole=WeaponPartMotionRole.classify(self.currentWeaponId, clone.Name),
            -- This entire material primitive is authored in Blender.
            -- Never apply rank-wide BasePart.Color recolors to its PBR maps.
            isPbrMesh=true,
        })
       end
      end
    end
    -- Existing local FX and reload samples must keep functional anchors.
    -- All are fully transparent non-colliding client-owned primitives.
    local function anchor(name)
        local x, y, z = WeaponPbrFxSockets.get(weaponId, name)
        if x == nil then return end
        self:_addPart(model, "Part", name,
            Vector3.new(0.02, 0.02, 0.02), Color3.fromRGB(25, 25, 25),
            CFrame.new(x, y, z), MATERIAL_SMOOTH, 1)
    end
    if weaponId == "Pistol" or weaponId == "VectorSMG" then
        anchor("Muzzle")
        anchor("EjectionPort")
    elseif weaponId == "AssaultRifle" then
        anchor("FlashHider")
        anchor("EjectionPort")
    elseif weaponId == "Shotgun" then
        anchor("MuzzleRing")
        anchor("ShotgunEjectionPort")
        -- Server-confirmed reload still animates one visible shell, as it
        -- does for the procedural shotgun. Never create it per round/frame.
        local shellAxis = CFrame.Angles(math.pi / 2, 0, 0)
        self:_addPart(model, "Part", "LoadingShellBody",
            Vector3.new(0.13, 0.23, 0.13), Color3.fromRGB(166, 46, 37),
            CFrame.new(-0.35, -0.29, 0.24) * shellAxis,
            MATERIAL_SMOOTH, 1, Enum.PartType.Cylinder)
        self:_addPart(model, "Part", "LoadingShellBrass",
            Vector3.new(0.138, 0.055, 0.138), Color3.fromRGB(205, 171, 96),
            CFrame.new(-0.35, -0.29, 0.38) * shellAxis,
            MATERIAL_METAL, 1, Enum.PartType.Cylinder)
    elseif weaponId == "Sniper" then
        anchor("MuzzleBrake")
        anchor("SniperEjectionPort")
    end
    self.currentWeaponImported = true
    self.currentWeaponHasPbrMagazine = weaponId == "Pistol"
        and selected.IRONYARD_Pistol_Magazine ~= nil
    self.activeMeshLod = lod
    model:SetAttribute("IronYardWeaponSource", "PBR_MESH")
    model:SetAttribute("IronYardWeaponLOD", lod)
    return true
end

function WeaponVisuals:_buildVariant(model,id)
    local short = id == "Revolver"
    local long = id == "Marksman"
    local reach = short and 1.08 or long and 2.45 or 1.53
    local dark = Color3.fromRGB(41,49,56)
    local steel = Color3.fromRGB(109,120,125)
    local stripe = short and Color3.fromRGB(230,153,75) or long and Color3.fromRGB(149,184,105) or Color3.fromRGB(76,207,204)
    local function piece(name,x,y,z,w,h,d,color,angle,shape)
        local material = Enum.Material[WeaponVariantFinish.materialFor(name)]
        self:_addPart(model,"Part",name,Vector3.new(w,h,d),color,CFrame.new(x,y,z)
            * CFrame.Angles(0,angle or 0,0),material,nil,shape)
    end
    self:_addArms(model,id)
    if not short then
        piece("EjectionPort",0.173,0.055,-0.28,0.018,0.098,0.30,steel)
        piece("BoltInset",0.184,0.055,-0.28,0.015,0.064,0.23,dark)
    end
    if short then
        piece("Receiver",0,0,0.05,0.28,0.37,0.16,dark)
        piece("TopStrap",0,0.209,-0.25,0.19,0.052,0.63,dark)
        piece("Yoke",0,-0.213,-0.25,0.17,0.054,0.59,dark)
        piece("Hammer",0,0.154,0.159,0.064,0.085,0.1,steel)
    else
        piece("Receiver",0,0,-0.23,0.34,0.37,1.15,dark)
    end
    piece("TriggerGuard",0,-0.32,-0.13,0.07,0.035,0.23,dark)
    piece("Trigger",0,-0.234,-0.092,0.043,0.092,0.044,steel)
    piece("Grip",0,-0.34,0.1,0.23,0.51,0.31,steel)
    local breech = short and 0.47 or 0
    piece("Barrel",0,0.065,-(reach+breech)/2,0.17,0.17,reach-breech,steel)
    piece("Muzzle",0,0.065,-reach,0.23,0.23,0.21,dark)
    piece("Post",0,0.23,-reach+0.12,0.042,0.14,0.05,stripe)
    if short then
        piece("Cylinder",0,0,-0.26,0.41,0.46,0.46,steel,math.pi/2,Enum.PartType.Cylinder)
        for i=0,5 do
            local a = i*math.pi/3
            local x,y = math.cos(a),math.sin(a)
            piece("Chamber",x*0.15,y*0.15,-0.05,0.024,0.083,0.083,stripe,math.pi/2,Enum.PartType.Cylinder)
            piece("Flute",x*0.219,y*0.219,-0.29,0.23,0.04,0.04,dark,math.pi/2,Enum.PartType.Cylinder)
        end
    else
        piece("Magazine",0,-0.38,-0.28,0.22,long and 0.35 or 0.59,0.31,steel)
        piece("MagazineBase",0,long and -0.563 or -0.683,-0.28,0.25,0.046,0.34,dark)
        if long then
            piece("CheekRest",0,0.112,0.616,0.27,0.068,0.48,steel)
            piece("BarrelCollar",0,0.065,-1.73,0.22,0.227,0.227,dark,math.pi/2,Enum.PartType.Cylinder)
        else
            piece("ForeGrip",0,-0.24,-1.14,0.18,0.24,0.154,steel)
        end
        piece("Stock",0,-0.04,0.55,0.25,0.32,long and 0.71 or 0.43,dark)
        piece("Handguard",0,0,-1.02,0.31,0.32,long and 1.24 or 0.61,dark)
        for i=1,long and 8 or 4 do
            piece("Vent",0,0.01,-0.71-i*0.1,0.325,0.11,0.048,steel)
        end
    end
    for _,side in ipairs({-1,1}) do
        piece("RearSight",side*0.091,0.235,0.09,0.045,0.14,0.075,steel)
        piece("Inlay",side*0.173,0.096,-0.12,0.018,0.057,0.33,stripe)
    end
end

function WeaponVisuals:_buildGeometry(model, weaponId)
	if chassis[weaponId] then
        if weaponId ~= "VectorSMG" or not self:_createImportedWeapon(model, weaponId) then
            self:_buildVariant(model, weaponId)
        end
    elseif weaponId == "AssaultRifle" then
        if not self:_createImportedWeapon(model, "AssaultRifle") then
            self:_createAssaultRifle(model)
        end
    elseif weaponId == "Shotgun" then
        if not self:_createImportedWeapon(model, "Shotgun") then
            self:_createShotgun(model)
        end
    elseif weaponId == "Sniper" then
        if not self:_createImportedWeapon(model, "Sniper") then
            self:_createSniper(model)
        end
	elseif weaponId == "Knife" then
        if not self:_createImportedWeapon(model, "Knife") then
            self:_createKnife(model)
        end
	else
        if not self:_createImportedWeapon(model, "Pistol") then
            self:_createPistol(model)
        end
	end

end

-- Construct a display-only rig with no camera binding, arms or live weapon state.
function WeaponVisuals:previewModel(weaponId)
    assert(self.WeaponConfig.isValid(weaponId))
    local model = Instance.new("Model")
    model.Name = weaponId
    local display = setmetatable({
        currentWeaponId = weaponId,
        WeaponConfig = self.WeaponConfig,
        model = model,
        parts = {},
        _addArms = function() end,
    }, WeaponVisuals)
    display:_buildGeometry(model, weaponId)
    display:_applyCareerFinish()
    for _, entry in ipairs(display.parts) do
        if entry.baseTransparency == 1 then
            entry.part:Destroy()
        else
            entry.part.CFrame = entry.offset
            entry.part.LocalTransparencyModifier = 0
        end
    end
    return model
end

function WeaponVisuals:setWeapon(weaponId)
    -- No timing overhead unless the owner enables the private PERF panel.
    local startedAt = WeaponSwapMetrics.isEnabled() and os.clock() or nil
    -- Only REAL weapon changes may park the previous model. An idle LOD
    -- rebuild calls setWeapon on the same ID and must destroy the old mesh
    -- instead of retaining a stale LOD behind a graphics-preset change.
    local previousModel, previousParts = self.model, self.parts
    local previousWeaponId = self.currentWeaponId
    local previousCrewView = self.activeCrewView
    local wantedCrewView = SurvivalViewArms.get()
    local changingWeapon = previousModel ~= nil and previousWeaponId ~= weaponId
    local reused = nil
    if changingWeapon then
        local retained = self.cachedViewmodel
        self.cachedViewmodel = nil
        if retained then
            local wantedLod = WeaponMeshPolicy.lod(
                Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
                UserInputService.TouchEnabled)
            if retained.crewView == wantedCrewView and WeaponViewmodelCachePolicy.canReuse(
                retained, weaponId, wantedLod, os.clock()) then
                reused = retained
            else
                retained.model:Destroy()
            end
        end
    end
    local previousImported = self.currentWeaponImported
    local previousLod = self.activeMeshLod
    local previousDetailTier = self.detailTier
    local previousPbrMagazine = self.currentWeaponHasPbrMagazine
    -- A late PBR LOD refresh may change which authored magazine exists.
    self.currentWeaponHasPbrMagazine = false
    if previousWeaponId ~= weaponId then ReloadAudio.stop() end
	self.currentWeaponId = weaponId
    self.pendingCartridge = nil -- cancel unplayed pump/bolt on weapon swap
    self.pendingLocalFlashAt = nil -- prevent late flash from previous weapon
    self.aimBlend = 0
    -- Resolve ADS only AFTER choosing procedural or PBR mesh. Their
    -- rear sights have different authored positions in weaponforge.
    self.aimPose = nil
	self.equipStartedAt = os.clock()
	self.recoil = 0
    self.inspectActive = false
    self.fireStartedAt = -math.huge
    self.shotTiltScale = 1
    self.reloadActive = false
    self.reloadEndsAt = nil
    self.reloadCueProgress = 0
    self.reloadShellCount = 1
    self.reloadBlend = 0
    self.reloadHandX, self.reloadHandY, self.reloadHandZ = 0, 0, 0
    self.magazineDipBlend = 0
    self.pistolOffhandAlpha = 0
    self.lastAmmoLoaded = nil
    self.reloadFinishedAt = -math.huge
    self.lastCameraPosition = nil
    self.lastCameraCFrame = nil
    if changingWeapon and WeaponViewmodelCachePolicy.shouldStore(
        previousWeaponId, weaponId, #previousParts) then
        -- A single fully built model/metadata pair survives a rapid A/B
        -- toggle for only a few seconds. It has no Parent while inactive:
        -- no render, physics, queries, camera hooks or extra signal handlers.
        previousModel.Parent = nil
        self.cachedViewmodel = {
            weaponId = previousWeaponId, model = previousModel,
            parts = previousParts, imported = previousImported,
            lod = previousLod, detailTier = previousDetailTier,
            hasPbrMagazine = previousPbrMagazine == true,
            stashedAt = os.clock(), crewView = previousCrewView,
        }
        self.model = nil
        self.parts = {}
        self.lastViewmodelHidden = nil
        self.detailTier = nil
    else
        self:_clearModel()
    end
    self.currentWeaponImported = false
    self.activeMeshLod = nil
    self.nextWeaponMeshCheck = 0

    local model = reused and reused.model or Instance.new("Model")
    model.Name = weaponId .. "Viewmodel"
    if reused then
        self.model = model
        self.parts = reused.parts
        self.activeCrewView = reused.crewView
        self.currentWeaponImported = reused.imported
        self.activeMeshLod = reused.lod
        self.currentWeaponHasPbrMagazine = reused.hasPbrMagazine
        self.detailTier = reused.detailTier
        -- Match today's graphics preset before presenting old procedure
        -- details. This never recolors trusted imported PBR material maps.
        self:_syncDetailTier()
        -- Position cached parts against the CURRENT camera while unparented,
        -- preventing an old camera transform from flashing for one frame.
        local camera = workspace.CurrentCamera
        if camera then
            local root = camera.CFrame *
                (WEAPON_OFFSETS[weaponId] or WEAPON_OFFSETS.Pistol)
            for _, entry in ipairs(self.parts) do
                entry.part.CFrame = root * entry.offset
            end
        end
        if not self.spectating then model.Parent = camera or workspace end
        model:SetAttribute("IronYardWeaponUpgrade", nil)
    else
        if not self.spectating then model.Parent = workspace.CurrentCamera or workspace end
        self.model = model

        self:_buildGeometry(model, weaponId)
    if not self.currentWeaponImported then
        model:SetAttribute("IronYardWeaponSource", "PROCEDURAL_PARTS")
    end
    end -- new model construction (cache reuse keeps existing validated parts)
    local pose = WeaponAimPose.get(weaponId, self.currentWeaponImported)
    -- Imported mesh sight axes have a slight slope in Blender. Rotate the
    -- already-centered authored front/rear axis at equip time only, not on
    -- RenderStepped. Procedural fallback has pitch=0 and remains identical.
    self.aimPose = pose and (CFrame.new(pose.x, pose.y, pose.z)
        * CFrame.Angles(pose.pitch, 0, 0)) or nil
    self:_applyCareerFinish()
    self:_syncScopeVisibility()
    if startedAt then
        local kind = reused and "reuse" or (previousModel == nil and "initial"
            or (changingWeapon and "build" or "lod"))
        WeaponSwapMetrics.record(kind, os.clock() - startedAt, #self.parts,
            self.cachedViewmodel and #self.cachedViewmodel.parts or 0)
    end
end

-- Server-created PBR templates can arrive after the initial equip.
-- Upgrades are deferred until idle; all mesh validation precedes any swap.
function WeaponVisuals:_refreshImportedWeaponIfSafe(now)
    if now < self.nextWeaponMeshCheck then return end
    self.nextWeaponMeshCheck = now + 1.2
    -- Remote gunshot Parts have already been destroyed by Debris after
    -- playback. Release their stale Lua references even if combat stopped:
    -- previously cleanup only happened when another remote shot arrived.
    if #self.remoteSoundEmitters > 0 then
        WeaponAudio.pruneEndedEmitters(self.remoteSoundEmitters)
    end
    -- TTL cleanup shares the existing low-frequency LOD polling path; this
    -- never adds a task, Tween, RenderStep callback or per-frame scan.
    local retained = self.cachedViewmodel
    if retained and WeaponViewmodelCachePolicy.expired(retained, now) then
        retained.model:Destroy()
        self.cachedViewmodel = nil
    end
    if WeaponSwapMetrics.isEnabled() then
        WeaponSwapMetrics.noteCache(self.cachedViewmodel
            and #self.cachedViewmodel.parts or 0)
    end
    if not self.model or not self.currentWeaponId then return end

    local lod = WeaponMeshPolicy.lod(
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled)
    local crewChanged = SurvivalViewArms.get() ~= self.activeCrewView
    if not crewChanged and self.currentWeaponImported and self.activeMeshLod == lod then return end
    -- Cheap animation state test first. Avoid re-scanning dozens of material
    -- MeshParts and four SurfaceAppearance textures while firing or aiming.
    local safe = WeaponMeshRefresh.shouldRefresh(not crewChanged and self.currentWeaponImported,
        self.activeMeshLod, lod, true, {
            scoped = self.scoped,
            sprinting = self.sprinting,
            reloading = self.reloadActive,
            pendingCartridge = self.pendingCartridge ~= nil,
            pendingFlash = self.pendingLocalFlashAt ~= nil,
            aimBlend = self.aimBlend,
            reloadBlend = self.reloadBlend,
            stepBlend = self.stepBlend,
            swayMagnitude = self.sway.Magnitude,
            sinceReloadFinish = now - self.reloadFinishedAt,
            sinceShot = now - self.fireStartedAt,
            sinceEquip = now - self.equipStartedAt,
        })
    if not safe then return end
    local origin, _, availableLod = self:_selectImportedWeapon(self.currentWeaponId, lod)
    if crewChanged or (origin and (not self.currentWeaponImported or self.activeMeshLod ~= availableLod)) then
        -- This is not an actual equip. Preserve the currently interpolated
        -- camera, hands, aim, recoil and reload pose while rebuilding the
        -- visuals from newly replicated or higher/lower LOD meshes.
        -- The real weapon, ammo and all server-owned combat state stay put.
        local previousPose = WeaponMeshSwapState.capture(self)
        local weaponId = self.currentWeaponId
        self:setWeapon(weaponId)
        WeaponMeshSwapState.restore(self, previousPose)
        if self.currentWeaponImported then
            self.model:SetAttribute("IronYardWeaponUpgrade", "DEFERRED_IDLE")
        end
    end
end

function WeaponVisuals:setSprinting(isSprinting)
	self.sprinting = isSprinting
    if isSprinting then self.inspectActive = false end
end

function WeaponVisuals:setSpectating(watching)
    self.spectating=watching==true
    if self.spectating and self.model then
        self.model.Parent=nil
        self.pendingCartridge=nil
        self.pendingLocalFlashAt=nil
    end
end

function WeaponVisuals:_syncScopeVisibility()
    local hidden = ViewmodelRenderPolicy.hidden(self.currentWeaponId, self.scoped)
    if not ViewmodelRenderPolicy.needsUpdate(self.lastViewmodelHidden, hidden) then
        return
    end
    self.lastViewmodelHidden = hidden
    -- The model still moves every frame; opacity changes only when
    -- equipping or entering/exiting the sniper's optical scope.
    for _, entry in ipairs(self.parts) do
        local target = ViewmodelRenderPolicy.transparency(
            entry.baseTransparency, hidden)
        -- Pistol support hand is only visible during a confirmed reload.
        -- Initially hidden on equip and never leaked by ADS changes.
        if self.currentWeaponId == "Pistol"
            and string.sub(entry.part.Name, 1, 4) == "Left" then
            target = 1
        end
        if entry.part.Transparency ~= target then
            entry.part.Transparency = target
        end
    end
end

function WeaponVisuals:setScoped(isScoped)
    self.scoped = isScoped
    if isScoped then self.inspectActive = false end
    self:_syncScopeVisibility()
end

-- Cosmetic showcase only: F reproduces an original inspection pose without
-- touching the server ray, recoil, ammunition or accuracy.
function WeaponVisuals:inspect()
    local character = Players.LocalPlayer.Character
    local humanoid = CharacterPartCache.resolve(self.characterParts, character,
        findCharacterHumanoid, findCharacterRoot)
    if not WeaponInspectPolicy.canStart({
        weaponId = self.currentWeaponId,
        reloading = self.reloadActive,
        scoped = self.scoped,
        sprinting = self.sprinting,
        alive = humanoid ~= nil and humanoid.Health > 0,
    }) then
        return false
    end
    self.inspectStartedAt = os.clock()
    self.inspectActive = true
    return true
end

function WeaponVisuals:cancelInspect()
    self.inspectActive = false
end

function WeaponVisuals:_inspectMotion(now)
    if not self.inspectActive then return CFrame.new() end
    local pose = WeaponInspectPolicy.sample(now - self.inspectStartedAt)
    if not pose then
        self.inspectActive = false
        return CFrame.new()
    end
    return CFrame.new(pose.x, pose.y, pose.z)
        * CFrame.Angles(math.rad(pose.pitch), math.rad(pose.yaw), math.rad(pose.roll))
end

-- Reload state comes only from server Ammo messages. Repeated snapshots
-- must not restart the timeline, and canceled reloads fade out smoothly.
function WeaponVisuals:setReloading(weaponId, active, loaded, capacity, reloadEndsAt)
    if weaponId ~= self.currentWeaponId then return end
    local nowReloading = active == true
    local wasReloading = self.reloadActive
    if nowReloading then self.inspectActive = false end
    if nowReloading and not wasReloading then
        local duration = self.WeaponConfig.get(weaponId).reloadSeconds
        local elapsed = ReloadTimeline.elapsed(duration, reloadEndsAt, workspace:GetServerTimeNow())
        self.reloadStartedAt = os.clock() - elapsed
        self.reloadCueProgress = elapsed / duration
        ReloadAudio.stop()
        -- Take the deficit from the server's first confirmed reload state.
        -- The server still replenishes the magazine only on completion.
        self.reloadShellCount = 1
        if weaponId == "Shotgun" and type(loaded) == "number"
            and type(capacity) == "number" and loaded == loaded
            and capacity == capacity and loaded >= 0 and capacity > loaded
            and loaded < math.huge and capacity < math.huge then
            self.reloadShellCount = math.clamp(math.floor(capacity - loaded), 1, 6)
        end
        self.reloadFinishedAt = -math.huge
    end
    if WeaponReloadFinishPolicy.confirmed(weaponId, wasReloading,
        nowReloading, self.lastAmmoLoaded, loaded, capacity) then
        self.reloadFinishedAt = os.clock()
        if weaponId == "Sniper" then ReloadAudio.play("Bolt") end
        if weaponId == "AssaultRifle" then ReloadAudio.play("Lock") end
    elseif not nowReloading and (wasReloading or loaded == nil) then
        ReloadAudio.stop()
    end
    if nowReloading and ReloadTimeline.hasDeadline(reloadEndsAt) then
        self.reloadEndsAt = reloadEndsAt
    elseif not nowReloading then
        self.reloadEndsAt = nil
    end
    self.reloadActive = nowReloading
    if type(loaded) == "number" and loaded == loaded
        and loaded >= 0 and loaded < math.huge
        and type(capacity) == "number" and capacity > 0
        and capacity < math.huge and loaded <= capacity then
        self.lastAmmoLoaded = loaded
    end
end

-- Locate the actual animated first-person part for the ejector. A missing
-- viewmodel anchor never creates a casing at the camera origin.
function WeaponVisuals:_ejectCartridge(plan)
    if not self.model or not plan then return end
    local ejector = nil
    for _, entry in ipairs(self.parts) do
        if entry.part.Name == plan.anchor and entry.part.Parent == self.model then
            ejector = entry.part
            break
        end
    end
    if not ejector then return end

    -- Original per-weapon trajectories: the pistol flicks a short brass
    -- case, the AR sends it sideways, the shotgun extracts a heavier
    -- polymer hull on the pump beat, and the sniper releases after bolt pull.
    -- Each originates from the real animated PBR/fallback ejection port.
    local from = ejector.CFrame
        * CFrame.new(plan.origin[1], plan.origin[2], plan.origin[3])
    local to = from
        * CFrame.new(plan.travel[1], plan.travel[2], plan.travel[3])
        * CFrame.Angles(plan.tumble[1], plan.tumble[2], plan.tumble[3])
    self:_spawnTransient({
        name = "IronYardSpentCartridge",
        origin = from, target = to,
        size = Vector3.new(plan.size[1], plan.size[2], plan.size[3]),
        endSize = Vector3.new(plan.size[1], plan.size[2], plan.size[3]),
        shape = Enum.PartType.Cylinder,
        material = plan.hull and MATERIAL_SMOOTH or MATERIAL_METAL,
        reflectance = plan.reflectance,
        color = Color3.fromRGB(plan.tint[1], plan.tint[2], plan.tint[3]),
        alpha = 0, duration = plan.duration, priority = 1,
        arcHeight = plan.arc, gravityDrop = plan.drop,
        spinAngle = plan.spin, linear = true,
    })
end

function WeaponVisuals:kick(weaponId, followUp)
    local config = self.WeaponConfig.get(weaponId)
    if not config or weaponId ~= self.currentWeaponId then return end
    self.inspectActive = false
    self.recoil = WeaponFeel.kick(weaponId, self.recoil, config.recoilKick or 0.08)
    self.fireStartedAt = os.clock()
    self.touchShot = UserInputService:GetLastInputType() == Enum.UserInputType.Touch
    self.shotTiltScale = WeaponFeel.shotTiltScale(weaponId, followUp)
    -- Schedule visible first-person FX until AFTER the final camera-aligned
    -- viewmodel pose is written. No 1-frame-old muzzle/receiver coordinates.
    self.pendingLocalFlashAt = weaponId ~= "Knife" and self.fireStartedAt or nil
    local count = (self.cartridgeShots[weaponId] or 0) + 1
    self.cartridgeShots[weaponId] = count
    local plan = CartridgeEjection.plan(weaponId,
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled, count)
    -- Even a zero-delay pistol/AR casing waits until the updated slide and
    -- ejection port have been rendered. Delayed pump/bolt retain their beat.
    -- Only one pending shell: repeated shots before a frame drop older FX.
    self.pendingCartridge = plan and {
        at = self.fireStartedAt + plan.delay,
        weaponId = weaponId, plan = plan,
    } or nil
end


function WeaponVisuals:_getAnimationCFrame(deltaTime, camera, motion, reloadingPose)
	local mouseDelta = UserInputService:GetMouseDelta()
    -- On touch/gamepad GetMouseDelta is often zero even while the camera
    -- turns. Reuse its actual angular change without moving the hit ray.
    local pitch, yaw = 0, 0
    if self.lastCameraCFrame then
        local delta = self.lastCameraCFrame:ToObjectSpace(camera.CFrame)
        pitch, yaw = delta:ToOrientation()
    end
    self.lastCameraCFrame = camera.CFrame
    local swayX, swayY = WeaponSway.target(mouseDelta.X, mouseDelta.Y,
        UserInputService.TouchEnabled or UserInputService.GamepadEnabled,
        pitch, yaw, deltaTime)
    local targetSway = Vector2.new(swayX, swayY)
	local swayAlpha = ViewmodelRenderPolicy.blendAlpha(deltaTime, 14)
	self.sway = self.sway + (targetSway - self.sway) * swayAlpha

	local timeNow = os.clock()
    local sprintBlend = self.sprintBlend * (1 - self.aimBlend)
    -- Bob follows actual movement and shares the sprint pose transition.
    local movement = motion or 0
    local bobAmount = (0.014 + 0.021 * sprintBlend) * movement
    local cadence = 10 + 3.5 * sprintBlend
    self.stepPhase = (self.stepPhase + cadence * deltaTime * movement) % (math.pi * 2)
    local swayFactor, bobFactor = WeaponAimPose.damping(self.aimBlend)
    local feel = WeaponFeel.get(self.currentWeaponId)
    local backScale, pitchScale, lateralScale = WeaponFeel.aimRecoilScale(
        feel, self.aimBlend, self.touchShot, GuiService.ReducedMotionEnabled)
    local reduced = GuiService.ReducedMotionEnabled
    bobAmount *= bobFactor * (reduced and 0 or 1 - 0.65 * reloadingPose)
    if reduced then swayFactor = 0 end
	local bob = CFrame.new(
		math.sin(self.stepPhase) * bobAmount,
		math.abs(math.cos(self.stepPhase)) * bobAmount * 0.7,
		self.recoil * backScale
	)

    local equipRemaining = 1 - smoothStep((timeNow - self.equipStartedAt) / feel.equipSeconds)
    local equipMotion = CFrame.new(0, -feel.equipDrop * equipRemaining, feel.equipBack * equipRemaining)
        * CFrame.Angles(math.rad(feel.equipPitch * equipRemaining),
            math.rad(feel.equipYaw * equipRemaining), 0)

    local fireAlpha = WeaponFeel.shotEnvelope(self.currentWeaponId,
        timeNow - self.fireStartedAt)
    local fireTilt = fireAlpha * self.shotTiltScale
    local fireMotion = CFrame.new(0, 0, fireAlpha * feel.back * backScale)
        * CFrame.Angles(math.rad(fireTilt * feel.pitch * pitchScale),
            math.rad(fireTilt * feel.yaw * lateralScale),
            math.rad(fireTilt * feel.roll * lateralScale))

	local swayMotion = CFrame.Angles(self.sway.Y * swayFactor,
        self.sway.X * swayFactor, self.sway.X * 0.45 * swayFactor)
	local sprintOffset = SPRINT_OFFSETS[self.currentWeaponId] or CFrame.new()
	local sprintMotion = CFrame.new():Lerp(sprintOffset, sprintBlend)
	local inspectMotion = self:_inspectMotion(timeNow)

    -- Common server-timed reload progression, visibly different mechanical
    -- grip and roll per original weapon. Never changes the server reload.
    local reloadMotion = CFrame.new(feel.reloadX * reloadingPose,
        feel.reloadY * reloadingPose, feel.reloadZ * reloadingPose)
        * CFrame.Angles(math.rad(feel.reloadPitch * reloadingPose),
            math.rad(feel.reloadYaw * reloadingPose),
            math.rad(feel.reloadRoll * reloadingPose))
	return sprintMotion * bob * swayMotion * fireMotion * reloadMotion * equipMotion * inspectMotion
end
-- Samples are captured only for the owner/Studio PERF panel. Publish
-- diagnostics via client-owned local Player attributes once per second:
-- no RemoteEvents, server telemetry, UI allocations, or gameplay effects.
function WeaponVisuals:_finishPrivatePerfFrame(startedAt, frameDt)
    if startedAt == nil then return end
    local snapshot = WeaponRenderDiagnostics.record(
        self.privatePerfWindow, frameDt, os.clock() - startedAt)
    if not snapshot then return end
    local fxActive = 0
    for _ in pairs(self.activeTransientIndices) do
        fxActive += 1
    end
    local player = Players.LocalPlayer
    player:SetAttribute("IronYardPerfWeaponSamples", snapshot.count)
    player:SetAttribute("IronYardPerfWeaponMeanMs", snapshot.meanMs)
    player:SetAttribute("IronYardPerfWeaponPeakMs", snapshot.peakMs)
    player:SetAttribute("IronYardPerfWeaponParts", #self.parts)
    player:SetAttribute("IronYardPerfWeaponLOD", self.activeMeshLod)
    player:SetAttribute("IronYardPerfWeaponWantedLOD",
        WeaponMeshPolicy.lod(player:GetAttribute("IronYardGraphicsPreset"), UserInputService.TouchEnabled))
    player:SetAttribute("IronYardPerfWeaponId", self.currentWeaponId or "NONE")
    player:SetAttribute("IronYardPerfWeaponSource",
        not self.model and "NONE" or (self.currentWeaponImported and "PBR" or "PARTS"))
    player:SetAttribute("IronYardPerfFxActive", fxActive)
    player:SetAttribute("IronYardPerfFxCap", self.adaptiveCombatFxCap or 0)
    player:SetAttribute("IronYardPerfRemoteAudioRefs", #self.remoteSoundEmitters)
end

function WeaponVisuals:_render(deltaTime)
    local privatePerfStart = self.privatePerfEnabled and os.clock() or nil
    -- Preserve actual wall-clock recoil/FX expiry, but cap interpolation after
    -- Android backgrounding or a frame hitch to avoid single-frame pose snaps.
    local animationDt = ViewmodelRenderPolicy.animationDelta(deltaTime)
    self.adaptiveCombatFxCap = AdaptiveCombatFxPolicy.sample(
        self.adaptiveCombatFx, deltaTime,
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled)
    -- Pool opacity/expiry is serviced at 8 Hz, not via a Tween and Debris
    -- allocation for every bullet. Reuses the existing RenderStepped hook.
    local clock = os.clock()
    if self.hasActiveImpactMarks and clock >= self.nextImpactMarkUpdateAt then
        self.nextImpactMarkUpdateAt = clock + 0.125
        self:_updateImpactMarks(clock)
    end
    -- Sub-300ms effects need smooth animation. The existing render callback
    -- owns their lifecycle; no extra frame loop, task, Tween or Debris entry.
    if next(self.activeTransientIndices) then
        self:_updateTransientFx(clock)
    end
	local camera = workspace.CurrentCamera
	if self.spectating or not camera or not self.model then
        self:_finishPrivatePerfFrame(privatePerfStart, deltaTime)
		return
	end

	if self.model.Parent ~= camera then
		self.model.Parent = camera
	end

    self:_refreshImportedWeaponIfSafe(clock)
    self.recoil = WeaponFeel.recover(self.currentWeaponId, self.recoil, deltaTime)

    -- Raise the weapon faster than it lowers and settle even while scoped.
    local sprintPoseActive = self.sprinting and not self.scoped
    local sprintTarget = sprintPoseActive and 1 or 0
    local sprintRate = sprintPoseActive and 12 or 27
    self.sprintBlend += (sprintTarget - self.sprintBlend)
        * ViewmodelRenderPolicy.blendAlpha(animationDt, sprintRate)

    -- The optical sniper HUD completely hides the weapon meshes. Updating
    -- every PBR material primitive and glove CFrame is wasted while idle.
    -- Keep the camera orientation current so fast Android turns DO NOT
    -- produce a stale one-frame sway burst when the scope closes.
    -- Skip invisible frames while a bolt casing is still scheduled for
    -- the future. Render its due frame with camera-aligned ejection anchors;
    -- never defer a queued flash or an active server-confirmed reload.
    -- Transient tracers, spent cases and impact marks are already updated.
    if ViewmodelRenderPolicy.skipHiddenSniper(self.currentWeaponId, self.scoped,
        self.lastViewmodelHidden, self.reloadActive, self.pendingLocalFlashAt,
        self.pendingCartridge, clock) then
        self.lastCameraCFrame = camera.CFrame
        self.sway = self.sway * (1 - ViewmodelRenderPolicy.blendAlpha(animationDt, 14))
        self:_finishPrivatePerfFrame(privatePerfStart, deltaTime)
        return
    end

    local now = os.clock()
    local reloadConfig = self.WeaponConfig.get(self.currentWeaponId)
    local reloadSeconds = reloadConfig and reloadConfig.reloadSeconds or 2
    local progress = math.clamp((now - self.reloadStartedAt) / math.max(reloadSeconds, 0.25), 0, 1)
    if self.reloadActive then
        if self.reloadEndsAt then
            progress = ReloadTimeline.progress(reloadSeconds, self.reloadEndsAt, workspace:GetServerTimeNow())
        end
        progress = math.max(progress, self.reloadCueProgress)
        local cue = ReloadTimeline.cue(self.currentWeaponId, self.reloadCueProgress, progress, self.reloadShellCount)
        if cue then ReloadAudio.play(cue) end
        self.reloadCueProgress = progress
    end
    local reloadTarget = self.reloadActive and 1 or 0
    -- Both the ADS return and reload presentation share one real-time
    -- exponential easing factor independent of Android frame cadence.
    local poseAlpha = ViewmodelRenderPolicy.blendAlpha(animationDt, 13)
    self.reloadBlend += (reloadTarget - self.reloadBlend) * poseAlpha
    -- Frame-rate-independent smoothing keeps the physical magazine aligned
    -- with the returning glove even when the server interrupts a reload.
    local handAlpha = ViewmodelRenderPolicy.blendAlpha(animationDt, 14)
    local magazineTarget = self.reloadActive
        and smoothStep(math.clamp((progress - 0.22) / 0.18, 0, 1))
            * (1 - smoothStep(math.clamp((progress - 0.58) / 0.18, 0, 1)))
        or 0
    self.magazineDipBlend += (magazineTarget - self.magazineDipBlend) * handAlpha
    local magazineDip = self.magazineDipBlend
    local reloadPose = self.reloadBlend * math.sin(math.pi * progress * 0.93)

    -- Cached character resolution: FindFirstChild only when the character
    -- changes or a cached part leaves, never on every rendered frame.
    local character = Players.LocalPlayer.Character
    local humanoid, rootPart = CharacterPartCache.resolve(self.characterParts,
        character, findCharacterHumanoid, findCharacterRoot)
    local moving = 0
    if humanoid and rootPart and humanoid.Health > 0
        and humanoid.FloorMaterial ~= Enum.Material.Air then
        local velocity = rootPart.AssemblyLinearVelocity
        local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
        moving = math.clamp(horizontalSpeed / math.max(12, humanoid.WalkSpeed), 0, 1)
    end
    self.stepBlend += (moving - self.stepBlend)
        * ViewmodelRenderPolicy.blendAlpha(animationDt, 9)

	local offset = WEAPON_OFFSETS[self.currentWeaponId] or WEAPON_OFFSETS.Pistol
    local aimTarget = self.scoped and self.currentWeaponId ~= "Sniper" and 1 or 0
    self.aimBlend += (aimTarget - self.aimBlend) * poseAlpha
    -- Blend the full viewmodel root toward each weapon's rear iron sight.
    -- Sniper keeps its dedicated optical overlay and hidden scoped weapon.
    local rootPose = self.aimPose and offset:Lerp(self.aimPose, self.aimBlend)
        or offset
    local root = camera.CFrame * rootPose
        * self:_getAnimationCFrame(animationDt, camera, self.stepBlend, reloadPose)

    -- Short, mechanically coherent motions for actual moving weapon parts.
    -- No physics, sounds or network calls: these offsets are client-only.
    local shotAge = now - self.fireStartedAt
    -- A single equipped gun is animated. No longer evaluate the four
    -- mechanical firing curves for inactive weapons on RenderStepped.
    local actionTravel = WeaponFeel.mechanism(self.currentWeaponId, shotAge)
    -- The PBR pistol slide / AR charging handle cycles after an actually
    -- refilled magazine, never after a cancelled or rejected reload.
    local rack = WeaponReloadFinishPolicy.sample(self.currentWeaponId,
        now - self.reloadFinishedAt, self.reloadActive)
    actionTravel = math.max(actionTravel, rack)
    local feel = WeaponFeel.get(self.currentWeaponId)
    -- AR magazine: the left glove reaches the detachable PBR/Part magazine
    -- and follows its downward travel. Shotgun: the glove follows the visible
    -- loading shell toward its real port, then returns to the pump. The
    -- 3D forearm, sleeve, glove and straps keep ONE coherent transform.
    local shellBeat = self.currentWeaponId == "Shotgun"
        and ShotgunReloadVisual.phase(progress, self.reloadShellCount) or nil
    local handX, handY, handZ = WeaponReloadHandPlan.sample(
        self.currentWeaponId, progress, self.reloadActive,
        magazineDip, feel.handTravel,
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        self.currentWeaponImported, self.currentWeaponHasPbrMagazine, shellBeat)
    self.reloadHandX += (handX - self.reloadHandX) * handAlpha
    self.reloadHandY += (handY - self.reloadHandY) * handAlpha
    self.reloadHandZ += (handZ - self.reloadHandZ) * handAlpha
    local workingHand = CFrame.new(self.reloadHandX, self.reloadHandY, self.reloadHandZ)
    local pistolHandTarget = self.currentWeaponId == "Pistol"
        and WeaponReloadHandPlan.pistolVisibility(progress, self.reloadActive) or 0
    self.pistolOffhandAlpha += (pistolHandTarget - self.pistolOffhandAlpha) * handAlpha
    local pistolHandVisibility = self.pistolOffhandAlpha
    local boltLift, boltPull = 0, 0
    if self.currentWeaponId == "Sniper" then
        -- Shot bolt or fresh server-confirmed reload rack, never both.
        -- The existing PBR bolt and right glove use the same pose scalars.
        boltLift, boltPull = SniperBoltCycle.present(
            shotAge, now - self.reloadFinishedAt, self.reloadActive)
    end
    -- Only the sniper owns an animated right-hand bolt grip. Avoid
    -- constructing a throwaway CFrame for every pistol/rifle/pump frame.
    local hands = HAND_POSES[self.currentWeaponId]
    local boltHand
    if self.currentWeaponId == "Sniper" then
        local boltX, boltY, boltZ = WeaponReloadHandPlan.boltGrip(
            self.currentWeaponId, boltPull, boltLift, self.reloadActive, self.scoped)
        boltHand = CFrame.new(boltX, boltY, boltZ) * hands.right
            * CFrame.Angles(0, math.rad(15 * boltLift), math.rad(-18 * boltPull))
    end
    -- Pump and support hand move together on a shot; never pump the fore-end
    -- into the left glove while it is inserting a cartridge.
    local supportMotion = self.currentWeaponId == "Shotgun" and not self.reloadActive
        and CFrame.new(0, 0, actionTravel * feel.actionTravel * 0.72)
        or CFrame.new()
    local leftHandPose = hands and hands.left and supportMotion * hands.left * workingHand
    local shellX, shellY, shellZ, shellRoll
    if self.currentWeaponId == "Shotgun" then
        shellX, shellY, shellZ, shellRoll = ShotgunReloadVisual.sample(
            progress, self.reloadActive,
            Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
            self.reloadShellCount)
    end

    -- PBR glTF components may be split into several material MeshParts.
    -- Lazy shared transforms are computed at most once in this frame;
    -- the exact same pose is then applied to each primitive.
    local drumMotion
    local shellMotion, magazineMotion, mechanismMotion, boltMotion
    for _, entry in ipairs(self.parts) do
        local localOffset = entry.offset
        -- Resolve at equip/LOD swap, never parse part names on RenderStepped.
        local role = entry.motionRole
        if role == WeaponPartMotionRole.LEFT_HAND then
            if self.currentWeaponId == "Pistol" then
                local opacity = math.max(
                    ViewmodelRenderPolicy.transparency(entry.baseTransparency,
                        self.lastViewmodelHidden == true),
                    1 - pistolHandVisibility)
                if entry.part.Transparency ~= opacity then
                    entry.part.Transparency = opacity
                end
                -- Hidden support glove and sleeve resume on the current frame.
                if opacity >= 1 then continue end
            end
            if entry.handOffset and leftHandPose then
                localOffset = leftHandPose * entry.handOffset
            end
        elseif role == WeaponPartMotionRole.SNIPER_RIGHT_HAND then
            if entry.handOffset then localOffset = boltHand * entry.handOffset end
        elseif role == WeaponPartMotionRole.SHOTGUN_LOADING_SHELL then
            if shellX then
                if not shellMotion then
                    shellMotion = CFrame.new(shellX, shellY, shellZ)
                        * CFrame.Angles(0, 0, shellRoll)
                end
                localOffset = localOffset * shellMotion
            end
            local targetAlpha = shellX and not self.lastViewmodelHidden and 0 or 1
            if entry.part.Transparency ~= targetAlpha then
                entry.part.Transparency = targetAlpha
            end
        elseif role == WeaponPartMotionRole.REVOLVER_DRUM then
            if not drumMotion then
                local turn = smoothStep(math.clamp(shotAge / 0.14, 0, 1))
                drumMotion = CFrame.new(-0.41 * magazineDip, -0.09 * magazineDip, 0)
                    * CFrame.Angles(0, 0, turn * math.pi / 3)
            end
            localOffset = drumMotion * localOffset
        elseif role == WeaponPartMotionRole.MAGAZINE then
            -- A detachable magazine can have multiple glTF material
            -- primitives. Sample its server-timed cosmetic pose only once.
            if not magazineMotion then
                local magX, magY, magZ, magRoll = WeaponMagazinePose.sample(
                    self.currentWeaponId, magazineDip, feel.magazineTravel,
                    self.currentWeaponImported, self.currentWeaponHasPbrMagazine)
                magazineMotion = CFrame.new(magX, magY, magZ)
                    * CFrame.Angles(0, 0, magRoll)
            end
            localOffset = localOffset * magazineMotion
        elseif role == WeaponPartMotionRole.RIFLE_CHARGING_HANDLE
            or role == WeaponPartMotionRole.PISTOL_SLIDE
            or role == WeaponPartMotionRole.SHOTGUN_PUMP then
            -- Keep slide, extractor, PBR details, pump and ejection socket on
            -- the same frame-accurate translation without rebuilding it.
            if not mechanismMotion then
                mechanismMotion = CFrame.new(0, 0, actionTravel * feel.actionTravel)
            end
            localOffset = localOffset * mechanismMotion
        elseif role == WeaponPartMotionRole.SNIPER_BOLT then
            -- The Blender bolt may include multiple PBR material primitives;
            -- all share the same unlock, pull and lock transform.
            if not boltMotion then
                boltMotion = CFrame.new(0.8 * feel.actionTravel * boltPull,
                    0, feel.actionTravel * boltPull)
                    * CFrame.Angles(0, 0, math.rad(32 * boltLift))
            end
            localOffset = localOffset * boltMotion
        end
        entry.part.CFrame = root * localOffset
    end

    -- Emission MUST happen after all parts have their current-frame CFrames.
    -- This closes the input-versus-render race on fast Android camera turns.
    local flashAt = self.pendingLocalFlashAt
    if flashAt ~= nil then
        self.pendingLocalFlashAt = nil
        if WeaponFxFramePolicy.flashReady(self.currentWeaponId, flashAt, now) then
            self:drawLocalMuzzleFlash()
        end
    end
    local pending = self.pendingCartridge
    if pending and now >= pending.at then
        self.pendingCartridge = nil
        if WeaponFxFramePolicy.casingReady(self.currentWeaponId,
            pending.weaponId, pending.at, now) then
            self:_ejectCartridge(pending.plan)
        end
    end
    self:_finishPrivatePerfFrame(privatePerfStart, deltaTime)
end

-- A single bounded client pool owns every short-lived visual Part
-- (except high-priority confirmed hit glints, which keep their separate HUD
-- priority rules). Every effect resets Shape, material, color and local light
-- state, so different kinds can safely reuse the SAME physical Part.
function WeaponVisuals:_spawnTransient(spec)
    local now = os.clock()
    local cap = math.min(TransientFxPool.cap(
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled),
        self.adaptiveCombatFxCap or TransientFxPool.MAX_PARTS)
    local slot, index = TransientFxPool.claim(self.transientParts,
        now, spec.duration, cap, spec.priority)
    if not slot then return false end
    -- Recycled slots keep the same numeric identity even when a local
    -- muzzle flash preempts lower-priority bot debris.
    self.activeTransientIndices[index] = true
    local part = slot.part
    if not part then
        part = Instance.new("Part")
        configurePart(part)
        slot.part = part
    end
    part.Name = spec.name
    part.Shape = spec.shape or Enum.PartType.Block
    part.Material = spec.material or MATERIAL_SMOOTH
    -- Recycled brass must never leave gloss on a later plastic dust puff.
    -- Reset for every pooled effect, not on every RenderStep.
    part.Reflectance = spec.reflectance or 0
    part.Color = spec.color
    part.Size = spec.size
    part.CFrame = spec.origin
    part.Transparency = spec.alpha
    -- A previously illuminated muzzle core must not light up reused debris.
    if slot.light then slot.light.Enabled = false end
    if spec.lightColor then
        if not slot.light then
            local light = Instance.new("PointLight")
            light.Brightness = 1.25
            light.Range = 9
            light.Shadows = false
            light.Parent = part
            slot.light = light
        end
        slot.light.Color = spec.lightColor
        slot.light.Enabled = true
    end
    slot.fromCFrame = spec.origin
    slot.toCFrame = spec.target or spec.origin
    slot.fromSize = spec.size
    slot.toSize = spec.endSize
    slot.resizes = TransientFxPool.resizes(spec.size, spec.endSize)
    slot.fromAlpha = spec.alpha
    slot.linear = spec.linear == true
    -- Reset when a pooled shell is reused as a tracer/impact/muzzle flash.
    slot.arcHeight = spec.arcHeight or 0
    slot.spinAngle = spec.spinAngle or 0
    -- Reset impact movement when this Part is recycled for another effect.
    slot.gravityDrop = spec.gravityDrop or 0
    slot.flicker = spec.flicker or 0
    -- Recycled slot can change from static muzzle core to moving tracer.
    -- Recalculate once per spawn, not on each mobile RenderStep.
    slot.moves = TransientFxPool.moves(spec.target ~= nil,
        slot.arcHeight, slot.gravityDrop, slot.spinAngle)
    part.Parent = workspace
    return true
end

function WeaponVisuals:_updateTransientFx(now)
    local cap = math.min(TransientFxPool.cap(
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled),
        self.adaptiveCombatFxCap or TransientFxPool.MAX_PARTS)
    for index in pairs(self.activeTransientIndices) do
        local slot = self.transientParts[index]
        local part = slot and slot.part
        local t = slot and TransientFxPool.progress(slot, now, index <= cap)
        if t and part then
            -- Original standard TweenInfo uses Quad.Out; tracers use Linear.
            local blend = slot.linear and t or (1 - (1 - t) * (1 - t))
            if slot.moves then
                local transform = slot.fromCFrame:Lerp(slot.toCFrame, blend)
                if slot.arcHeight > 0 then
                    transform *= CFrame.new(0,
                        CartridgeEjection.arc(t, slot.arcHeight), 0)
                end
                if slot.gravityDrop > 0 then
                    -- Analytic falling arc, no physics or Heartbeat tasks.
                    transform += Vector3.new(0, -slot.gravityDrop * t * t, 0)
                end
                if slot.spinAngle ~= 0 then
                    transform *= CFrame.Angles(0,
                        slot.spinAngle * t, slot.spinAngle * t * 0.6)
                end
                part.CFrame = transform
            end
            if slot.resizes then
                part.Size = slot.fromSize:Lerp(slot.toSize, blend)
            end
            local baseAlpha = slot.fromAlpha + (1 - slot.fromAlpha) * blend
            part.Transparency = math.clamp(baseAlpha
                + slot.flicker * (1 - baseAlpha) * math.abs(math.sin(t * 24)),
                0, 1)
            if not part.Parent then part.Parent = workspace end
        else
            -- Expired or excluded by a reduced graphics cap: retire this
            -- active index immediately. The pooled Part remains reusable.
            self.activeTransientIndices[index] = nil
            if part then
                if part.Parent then part.Parent = nil end
                if slot.light then slot.light.Enabled = false end
            end
        end
    end
end

-- A short high-speed segment is more legible than a stationary full-range
-- laser bar, especially on lower-resolution Android screens. The actual
-- raycast/hit registration remains completely server-owned.
function WeaponVisuals:drawTracer(origin, direction, range, accentColor, weaponId)
    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3"
        or direction.Magnitude < 0.01 then return end
    local profile = CombatVfxProfile.tracer(range)
    if not profile then return end
    local style = CombatVfxProfile.tracerStyle(weaponId, range)
    if not style then return end
    local aim = direction.Unit
    local distance = math.clamp(range, 0, 1500)
    local half = style.length * 0.5
    local startCenter = origin + aim * half
    local endCenter = origin + aim * math.max(half, distance - half)
    self:_spawnTransient({
        name = "IronYardFlightTracer",
        origin = CFrame.lookAt(startCenter, startCenter + aim),
        target = CFrame.lookAt(endCenter, endCenter + aim),
        size = Vector3.new(style.width, style.width, style.length),
        endSize = Vector3.new(style.endWidth, style.endWidth, style.length),
        alpha = style.alpha,
        material = MATERIAL_NEON,
        color = accentColor or Color3.fromRGB(style.tint[1], style.tint[2], style.tint[3]),
        duration = style.duration, priority = 2, linear = true,
    })
end

local function colorFromChannels(channels)
    return Color3.fromRGB(channels[1], channels[2], channels[3])
end

-- Only a bounded set of client-owned Parts exists for persistent marks.
-- Inactive entries are unparented rather than Destroyed, then immediately
-- reused on the next shot. The pool never participates in hit raycasts.
function WeaponVisuals:_trackImpactMark(now, duration, cap)
    local slot = ImpactMarkPool.claim(self.impactMarks, now, duration, cap)
    if not slot then return nil end
    self.hasActiveImpactMarks = true
    if not slot.part then
        local mark = Instance.new("Part")
        mark.Name = "IronYardBulletMark"
        configurePart(mark)
        mark.Shape = Enum.PartType.Cylinder
        mark.Material = MATERIAL_SMOOTH
        slot.part = mark
    end
    return slot.part
end

function WeaponVisuals:_updateImpactMarks(now)
    local preset = Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset")
    local allowed = CombatVfxProfile.budget(
        preset, UserInputService.TouchEnabled, 0).marks
    local anyLive = false
    for i, slot in ipairs(self.impactMarks) do
        -- Hidden marks can reappear when QUALITY is restored mid-lifetime.
        -- Their lifetime is independent of the current preset's visible cap.
        if ImpactMarkPool.live(slot, now) then
            anyLive = true
        end
        local mark = slot.part
        if mark then
            local alpha = ImpactMarkPool.alpha(slot, now, i <= allowed)
            if alpha then
                if not mark.Parent then mark.Parent = workspace end
                mark.Transparency = alpha
            elseif mark.Parent then
                mark.Parent = nil
            end
        end
    end
    self.hasActiveImpactMarks = anyLive
end

-- A short 3D glint appears only on the shooter's client when the server
-- confirms REAL damage. This does not change hitboxes or expose positions
-- to other players, and uses no additional remotes or uploaded assets.
function WeaponVisuals:drawConfirmedHit(position, headshot, killed)
    if typeof(position) ~= "Vector3" then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local view = camera.CFrame
    local toward = view.Position - position
    local distance = toward.Magnitude
    if distance < 0.1 then return end
    local settings = CombatVfxProfile.hitFeedback(
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled, distance,
        headshot == true, killed == true)
    if not settings then return end
    local now = os.clock()
    local priority = CombatVfxProfile.hitPriority(headshot == true, killed == true)
    if not CombatVfxProfile.shouldDisplayHit(now,
        self.lastConfirmedHitFxAt or -math.huge,
        self.lastConfirmedHitFxPriority or 0, priority) then return end
    self.lastConfirmedHitFxAt = now
    self.lastConfirmedHitFxPriority = priority

    local color = killed and Color3.fromRGB(247, 189, 105)
        or (headshot and Color3.fromRGB(255, 229, 151)
            or Color3.fromRGB(204, 231, 218))
    local center = position + toward.Unit * 0.12
    local thickness = settings.radius * 0.28
    local size = Vector3.new(thickness, thickness, settings.radius * 0.98)
    -- Face the camera at contact, leaving the target visible in the center.
    -- Only opacity changes afterwards; the first mark gets pool priority.
    for i = 1, settings.ticks do
        local angle = settings.firstAngle + (i - 1) * math.pi * 2 / settings.ticks
        local radial = view.RightVector * math.cos(angle) + view.UpVector * math.sin(angle)
        local tick = center + radial * settings.radius
        self:_spawnTransient({
            name = i == 1 and "IronYardConfirmedHit" or "IronYardHitSpark",
            origin = CFrame.lookAt(tick, tick + radial, -view.LookVector),
            size = size, endSize = size,
            material = MATERIAL_NEON,
            color = color,
            alpha = 0.10,
            duration = settings.duration,
            priority = i == 1 and 4 or 3,
            linear = true,
        })
    end
end

-- At most three accepted world pellet contacts. Unlike full impacts, these
-- glints never leave marks and allocate at most 1/2/3 local parts according
-- to ECO/BALANCED/QUALITY on the receiving device.
function WeaponVisuals:drawPelletImpacts(impacts)
    if typeof(impacts) ~= "table" then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local preset = Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset")
    local touch = UserInputService.TouchEnabled
    local drawn = 0
    for i = 1, math.min(#impacts, 3) do
        local info = impacts[i]
        if typeof(info) == "table" and typeof(info.position) == "Vector3"
            and typeof(info.normal) == "Vector3" and info.normal.Magnitude > 0.9 then
            local maxCount = CombatVfxProfile.pelletVisualCount(
                preset, touch, (camera.CFrame.Position - info.position).Magnitude)
            if drawn < maxCount then
                local profile = CombatVfxProfile.surface(info.material)
                if self:_spawnTransient({
                    name = "IronYardShotgunPellet",
                    origin = CFrame.new(info.position + info.normal.Unit * 0.09),
                    size = Vector3.new(0.12, 0.12, 0.12),
                    endSize = Vector3.new(0.34, 0.34, 0.34),
                    shape = Enum.PartType.Ball,
                    material = profile.sparks and MATERIAL_NEON or MATERIAL_SMOOTH,
                    color = rgb(profile.debris), alpha = 0.12,
                    duration = 0.18, priority = 2,
                }) then
                    drawn += 1
                end
            end
        end
    end
end

function WeaponVisuals:drawImpact(position, normal, materialName)
    if typeof(position) ~= "Vector3" or typeof(normal) ~= "Vector3"
        or normal.Magnitude < 0.9 then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local preset = Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset")
    local touch = UserInputService.TouchEnabled
    local distance = (camera.CFrame.Position - position).Magnitude
    preset = AdaptiveCombatFxPolicy.effectPreset(self.adaptiveCombatFx, preset, touch)
    local budget = CombatVfxProfile.budget(preset, touch, distance)
    if not budget then return end
    local now = os.clock()
    if now - (self.lastImpactAt or -math.huge) < budget.cooldown then return end
    self.lastImpactAt = now

    local surface = CombatVfxProfile.surface(materialName)
    local markStyle = CombatVfxProfile.markStyle(materialName)
    local motion = CombatVfxProfile.fragmentMotion(materialName)
    local n = normal.Unit
    local tint = colorFromChannels(surface.debris)
    if surface.sparks then tint = tint:Lerp(Color3.fromRGB(255, 242, 188), 0.35) end
    local reference = math.abs(n.Y) > 0.88 and Vector3.xAxis or Vector3.yAxis
    local tangent = n:Cross(reference).Unit
    local bitangent = n:Cross(tangent).Unit

    -- Embedded circular mark on the actual contact plane (no TextureIds,
    -- collision, server instances or permanently growing decal inventory).
    local mark = self:_trackImpactMark(now, budget.markSeconds, budget.marks)
    if not mark then return end
    mark.Color = colorFromChannels(surface.mark)
    mark.Material = markStyle.metallic and MATERIAL_METAL or MATERIAL_SMOOTH
    mark.Transparency = ImpactMarkPool.INITIAL_ALPHA
    local width = self.random:NextNumber(markStyle.widthMin, markStyle.widthMax)
    mark.Size = Vector3.new(markStyle.depth, width,
        width * self.random:NextNumber(markStyle.aspectMin, markStyle.aspectMax))
    mark.CFrame = CFrame.lookAt(position + n * markStyle.surfaceOffset, position + n)
        * CFrame.Angles(0, math.pi * 0.5, 0)
        * CFrame.Angles(self.random:NextNumber(0, math.pi * 2), 0, 0)
    mark.Parent = workspace

    -- Fleeting directional sparks for metal, glass glints, splinters for wood,
    -- and small dust/gravel for concrete and ground. All VFX are cosmetic.
    local fragments = distance > 55 and 1 or budget.fragments
    local fragmentScale = math.clamp(distance / 55, 1, 1.65)
    for _ = 1, fragments do
        local angle = self.random:NextNumber(0, math.pi * 2)
        local ring = tangent * math.cos(angle) + bitangent * math.sin(angle)
        local travel = (n * self.random:NextNumber(0.28, 0.68) + ring).Unit
        local reach = self.random:NextNumber(0.28, surface.spread)
        local length = fragmentScale * self.random:NextNumber(0.14,
            surface.sparks and 0.67 or (surface.glimmer and 0.37 or 0.30))
        local center = position + n * 0.07 + travel * (length * 0.35)
        local finish = center + travel * reach - Vector3.new(0, reach * 0.22, 0)
        self:_spawnTransient({
            name = surface.sparks and "IronYardRicochetSpark"
                or (surface.glimmer and "IronYardGlassGlint" or "IronYardSurfaceDebris"),
            origin = CFrame.lookAt(center, center + travel),
            target = CFrame.lookAt(finish, finish + travel),
            size = Vector3.new(fragmentScale * (surface.sparks and 0.034 or 0.065),
                fragmentScale * (surface.sparks and 0.034 or 0.045), length),
            endSize = Vector3.new(0.025, 0.025, 0.035),
            material = (surface.sparks or surface.glimmer)
                and MATERIAL_NEON or MATERIAL_SMOOTH,
            color = tint, alpha = surface.sparks and 0.02 or 0.16,
            duration = surface.sparks and 0.14 or 0.28, priority = 1,
            gravityDrop = motion.gravity * self.random:NextNumber(0.65, 1),
            spinAngle = motion.spin * self.random:NextNumber(-1, 1),
            flicker = motion.flicker,
        })
    end

    -- One short diffuse puff only at higher settings, never on ECO.
    if fragments >= 2 and not surface.sparks and not surface.glimmer
        and surface.dust ~= false then
        local start = CFrame.new(position + n * 0.13)
        self:_spawnTransient({
            name = "IronYardImpactDust",
            origin = start, target = start + n * 0.22,
            size = Vector3.new(0.18, 0.18, 0.18),
            endSize = Vector3.new(0.75, 0.50, 0.75),
            shape = Enum.PartType.Ball, material = MATERIAL_SMOOTH,
            color = tint, alpha = 0.76, duration = 0.25, priority = 1,
        })
    end
end

-- Remote combatants use an oriented, compact muzzle burst. Only desktop
-- QUALITY enables a short-lived local light: never a networked light source.
function WeaponVisuals:drawMuzzleFlash(origin, accentColor, shotDirection, localShot, weaponId)
    if typeof(origin) ~= "Vector3" then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local touch = UserInputService.TouchEnabled
    local budget = CombatVfxProfile.budget(
        AdaptiveCombatFxPolicy.effectPreset(self.adaptiveCombatFx,
            Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"), touch),
        touch, (camera.CFrame.Position - origin).Magnitude)
    if not budget then return end
    local direction = typeof(shotDirection) == "Vector3" and shotDirection.Magnitude > 0.01
        and shotDirection.Unit or camera.CFrame.LookVector
    local signature = CombatVfxProfile.muzzleSignature(weaponId)
    if not signature then return end
    local tint = accentColor or colorFromChannels(signature.tint)

    local aim = localShot and self.aimBlend or 0
    local localLightColor = nil
    if budget.muzzleLight then
        localLightColor = tint
    end
    self:_spawnTransient({
        name = "IronYardMuzzleCore", origin = CFrame.new(origin),
        size = Vector3.new(signature.coreRadius, signature.coreRadius,
            signature.coreRadius),
        endSize = Vector3.new(0.05, 0.05, 0.05),
        shape = Enum.PartType.Ball, material = MATERIAL_NEON,
        color = tint, alpha = localShot and (0.12 + 0.32 * aim) or 0,
        duration = signature.duration,
        priority = localShot and 4 or 3,
        lightColor = localLightColor,
    })

    for i = 1, budget.muzzleFins do
        self:_spawnTransient({
            name = "IronYardMuzzlePetal",
            origin = CFrame.lookAt(origin + direction * signature.advance,
                origin + direction) * CFrame.Angles(0, 0, (i - 1) * math.pi * 0.5),
            size = Vector3.new(signature.finThickness, signature.finWidth,
                signature.finLength),
            endSize = Vector3.new(0.035, 0.07, 0.17),
            material = MATERIAL_NEON, color = tint,
            alpha = signature.finAlpha + (1 - signature.finAlpha) * aim * 0.45,
            duration = signature.duration,
            priority = localShot and 4 or 2,
        })
    end
end

-- First-person weapons use their actual viewmodel muzzle, not the character's
-- head. For scoped sniper shots the hidden weapon does not flash on the reticle.
function WeaponVisuals:drawLocalMuzzleFlash()
    if self.currentWeaponId == "Knife" or (self.currentWeaponId == "Sniper" and self.scoped) then
        return
    end
    local camera = workspace.CurrentCamera
    if not camera then return end
    for _, entry in ipairs(self.parts) do
        if MUZZLE_NAMES[entry.part.Name] and entry.part.Parent then
            local direction = camera.CFrame.LookVector
            local advance = WeaponPbrFxSockets.muzzleAdvance(self.currentWeaponImported)
            self:drawMuzzleFlash(entry.part.Position + direction * advance,
                nil, direction, true, self.currentWeaponId)
            -- Subtle pooled smoke wisp on desktop BALANCED/QUALITY only.
            if MuzzleSmokePolicy.shouldEmit(self.muzzleSmoke, os.clock(),
                Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
                UserInputService.TouchEnabled, self.currentWeaponId) then
                local spec = MuzzleSmokePolicy.spec(self.currentWeaponId)
                local muzzle = entry.part.Position + direction * advance
                local start = muzzle + direction * 0.16
                local finish = start + direction * spec.length
                    + Vector3.new(0, spec.rise, 0)
                self:_spawnTransient({
                    name = "IronYardMuzzleSmoke",
                    origin = CFrame.lookAt(start, start + direction),
                    target = CFrame.lookAt(finish, finish + direction),
                    size = Vector3.new(spec.startSize, spec.startSize, spec.startSize),
                    endSize = Vector3.new(spec.endSize, spec.endSize, spec.endSize),
                    shape = Enum.PartType.Ball,
                    material = MATERIAL_SMOOTH,
                    color = Color3.fromRGB(174, 170, 158),
                    alpha = spec.alpha,
                    duration = spec.duration,
                    priority = 1,
                })
            end
            return
        end
    end
end

-- Playback from existing, approved Roblox sounds. The spatial audio
-- budget does NOT pretend these are final original licensed gun recordings.
function WeaponVisuals:_playSoundLayer(parent, layer, mix)
    if typeof(layer.soundId) ~= "string" or layer.soundId == "" then return end
    local sound = Instance.new("Sound")
    sound.SoundGroup = CombatMix.Guns
    sound.Name = "FireLayer"
    sound.SoundId = layer.soundId
    sound.Volume = math.clamp((layer.volume or 0.5) * mix.volume, 0, 2)
    sound.PlaybackSpeed = math.clamp((layer.playbackSpeed or 1)
        + self.random:NextNumber(-0.035, 0.035), 0.25, 3)
    sound.RollOffMaxDistance = mix.maxDistance
    sound.RollOffMinDistance = 6
    sound.Parent = parent
    -- Standard Roblox equalization on remote/distant shots only.
    -- Avoid an additional engine effect on full-band local/near shots.
    if (mix.highGain or 0) < 0 or (mix.midGain or 0) < 0 then
        local eq = Instance.new("EqualizerSoundEffect")
        eq.Name = "IronYardDistanceFilter"
        eq.LowGain = mix.lowGain or 0
        eq.MidGain = mix.midGain or 0
        eq.HighGain = mix.highGain or 0
        eq.Parent = sound
    end
    sound:Play()
end

-- Confirmed world contacts use a small, local pool of positional sounds.
function WeaponVisuals:playImpactSound(position, materialName, weaponId)
    local camera = workspace.CurrentCamera
    if not camera or typeof(position) ~= "Vector3" or type(materialName) ~= "string" then return end
    local distance = (camera.CFrame.Position - position).Magnitude
    if distance >= IMPACT_AUDIO_DISTANCE then return end
    local now = os.clock()
    if now - self.lastImpactSoundAt < IMPACT_AUDIO_COOLDOWN then return end
    self.lastImpactSoundAt = now

    local index = self.impactSoundIndex % IMPACT_AUDIO_VOICES + 1
    self.impactSoundIndex = index
    local sound = self.impactSoundVoices[index]
    if not sound then
        local emitter = Instance.new("Attachment")
        emitter.Name = "IronYardSurfaceImpact"
        emitter.Parent = workspace.Terrain
        sound = Instance.new("Sound")
        sound.Name = "SurfaceContact"
        sound.RollOffMode = Enum.RollOffMode.Linear
        sound.RollOffMinDistance = 14
        sound.SoundGroup = CombatMix.Effects
        sound.RollOffMaxDistance = IMPACT_AUDIO_DISTANCE
        sound.Parent = emitter
        self.impactSoundVoices[index] = sound
    end
    local surface = CombatVfxProfile.surface(materialName)
    local profile = surface.impactSound
    sound:Stop()
    if sound.SoundId ~= profile.soundId then sound.SoundId = profile.soundId end
    sound.Parent.WorldPosition = position
    local config = self.WeaponConfig.get(weaponId)
    local closeMetal = surface.sparks and distance < 18
    sound.Volume = profile.volume * (config and config.surfaceImpactGain or 1)
        * (closeMetal and 0.82 or 1)
    sound.PlaybackSpeed = profile.playbackSpeed + self.random:NextNumber(-0.04, 0.04)
    sound:Play()
end

-- First-person shots reuse fixed emitter/sound voices. Previously every
-- bullet created a Part, two Sounds and a Debris task, then destroyed them.
function WeaponVisuals:_playLocalFireSound(config, origin, mix)
    local voice = WeaponAudio.claimLocalVoice(self.localAudioVoices, os.clock())
    if not voice then return end
    local emitter = voice.emitter
    if not emitter or emitter.Parent == nil then
        emitter = Instance.new("Part")
        emitter.Name = "IronYardLocalFireVoice"
        configurePart(emitter)
        emitter.Transparency = 1
        emitter.Size = Vector3.new(0.2, 0.2, 0.2)
        emitter.Parent = workspace
        voice.emitter = emitter
        voice.sounds = {}
    end
    emitter.Position = origin
    local sounds = voice.sounds
    if not sounds then
        sounds = {}
        voice.sounds = sounds
    end

    local layers = config.soundLayers
    local count = 0
    if layers and #layers > 0 then
        count = math.min(#layers, mix.layers or #layers)
        for index = 1, count do
            local layer = layers[index]
            local sound = sounds[index]
            if not sound or sound.Parent ~= emitter then
                sound = Instance.new("Sound")
                sound.Name = "FireLayer" .. index
                sound.Parent = emitter
                sounds[index] = sound
            end
            sound.SoundGroup = CombatMix.Guns
            sound.SoundId = layer.soundId
            sound.Volume = math.clamp((layer.volume or 0.5) * mix.volume, 0, 2)
            sound.PlaybackSpeed = math.clamp((layer.playbackSpeed or 1)
                + self.random:NextNumber(-0.035, 0.035), 0.25, 3)
            sound.RollOffMaxDistance = mix.maxDistance
            sound.RollOffMinDistance = 6
            sound:Stop()
            sound:Play()
        end
    elseif config.fireSoundId then
        count = 1
        local sound = sounds[1]
        if not sound or sound.Parent ~= emitter then
            sound = Instance.new("Sound")
            sound.Name = "FireLayer1"
            sound.Parent = emitter
            sounds[1] = sound
        end
        sound.SoundGroup = CombatMix.Guns
        sound.SoundId = config.fireSoundId
        sound.Volume = math.clamp((config.fireVolume or 0.5) * mix.volume, 0, 2)
        sound.PlaybackSpeed = math.clamp((config.firePlaybackSpeed or 1)
            + self.random:NextNumber(-0.035, 0.035), 0.25, 3)
        sound.RollOffMaxDistance = mix.maxDistance
        sound.RollOffMinDistance = 6
        sound:Stop()
        sound:Play()
    end
    for index = count + 1, #sounds do
        local extra = sounds[index]
        if extra and extra.IsPlaying then extra:Stop() end
    end
end

function WeaponVisuals:playFireSound(weaponId, origin, localShot, followUp)
    local config = self.WeaponConfig.get(weaponId)
    if not config or typeof(origin) ~= "Vector3" then return end
    local camera = workspace.CurrentCamera
    if not camera then return end

    local ownShot = localShot == true
    if not ownShot then
        -- Keep the existing admission-time cleanup to avoid a stale voice
        -- budget if the next remote shot arrives before the 1.2s idle sweep.
        WeaponAudio.pruneEndedEmitters(self.remoteSoundEmitters)
    end
    local distance = ownShot and 0 or (camera.CFrame.Position - origin).Magnitude
    local mix = WeaponAudio.select(
        Players.LocalPlayer:GetAttribute("IronYardGraphicsPreset"),
        UserInputService.TouchEnabled, distance, ownShot, #self.remoteSoundEmitters, weaponId, followUp)
    if not mix then return end
    if ownShot then
        self:_playLocalFireSound(config, origin, mix)
        return
    end

    -- One cover ray ONLY for an admitted, distant remote sound. Ignore all
    -- fighters, the native camera and the viewmodel: their bodies do not
    -- acoustically block a shot. Collidable world cover does.
    if WeaponAudio.needsOcclusion(distance, ownShot) then
        table.clear(occlusionRaycastIgnore)
        table.insert(occlusionRaycastIgnore, camera)
        for _, participant in ipairs(Players:GetPlayers()) do
            if participant.Character then
                table.insert(occlusionRaycastIgnore, participant.Character)
            end
        end
        local bots = workspace:FindFirstChild("NeonStrikeBots")
        if bots then table.insert(occlusionRaycastIgnore, bots) end
        occlusionRaycastParams.FilterDescendantsInstances = occlusionRaycastIgnore
        local cover = workspace:Raycast(
            camera.CFrame.Position, origin - camera.CFrame.Position, occlusionRaycastParams)
        mix = WeaponAudio.occludedMix(mix, cover ~= nil)
    end

    local emitter = Instance.new("Part")
    emitter.Name = weaponId .. "FireSound"
    emitter.Anchored = true
    emitter.CanCollide = false
    emitter.CanQuery = false
    emitter.CanTouch = false
    emitter.Transparency = 1
    emitter.Size = Vector3.new(0.2, 0.2, 0.2)
    emitter.Position = origin
    emitter.Parent = workspace

    if config.soundLayers then
        for index, layer in ipairs(config.soundLayers) do
            if index > mix.layers then break end
            self:_playSoundLayer(emitter, layer, mix)
        end
    elseif config.fireSoundId then
        self:_playSoundLayer(emitter, {
            soundId = config.fireSoundId,
            volume = config.fireVolume,
            playbackSpeed = config.firePlaybackSpeed,
        }, mix)
    end

    if not ownShot then
        table.insert(self.remoteSoundEmitters, emitter)
    end
    Debris:AddItem(emitter, mix.lifetime)
end

return WeaponVisuals
