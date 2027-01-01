-- Lightweight, local lighting: one global tween and the streamed work-lights.
-- No added post-processing, shadow-casting lights, flashes, or render-loop work.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalPlan)
local profiles = {
	EMERGENCY = {ambient=Color3.fromRGB(95,99,111), outdoor=Color3.fromRGB(117,126,144),
		brightness=1.65, lamp=Color3.fromRGB(233,158,91), localPower=.86},
	RESTORED = {ambient=Color3.fromRGB(111,118,127), outdoor=Color3.fromRGB(123,135,148),
		brightness=1.92, lamp=Color3.fromRGB(225,239,222), localPower=1.28},
	ALERT = {ambient=Color3.fromRGB(106,94,105), outdoor=Color3.fromRGB(126,120,139),
		brightness=1.72, lamp=Color3.fromRGB(229,135,80), localPower=1.12},
	EVAC = {ambient=Color3.fromRGB(99,113,116), outdoor=Color3.fromRGB(117,135,145),
		brightness=1.80, lamp=Color3.fromRGB(122,225,199), localPower=1.22},
}
local transition = TweenInfo.new(2.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
return function()
	local current,queued
	local active = setmetatable({}, {__mode="k"})
	local function animate(instance, properties)
		local previous = active[instance]
		if previous then previous:Cancel() end
		local nextTween = TweenService:Create(instance,transition,properties)
		active[instance] = nextTween
		nextTween:Play()
	end
	local function paintLight(light, preset)
		local lens = light.Parent
		if light:IsA("PointLight") and light.Name == "IYWorkLight" and lens and lens:IsA("BasePart") then
			animate(light,{Color=preset.lamp,Brightness=preset.localPower})
			animate(lens,{Color=preset.lamp})
		end
	end
	local function mood()
		return Plan.lightMood(workspace:GetAttribute("IYSurvivalStage"),
			workspace:GetAttribute("IYSurvivalPowerCount") or 0,
			workspace:GetAttribute("IYSurvivalSurge") == true,GuiService.ReducedMotionEnabled)
	end
	local function refresh()
		queued = false
		local label = mood()
		if current == label then return end
		current = label
		local preset = profiles[label]
		animate(Lighting,{Ambient=preset.ambient,OutdoorAmbient=preset.outdoor,Brightness=preset.brightness})
		local fixtures = workspace:FindFirstChild("IronYardSurvivalLights")
		if fixtures then
			for _, object in ipairs(fixtures:GetDescendants()) do paintLight(object,preset) end
		end
	end
	local function request()
		if queued then return end
		queued = true
		task.defer(refresh)
	end
	for _, key in ipairs({"IYSurvivalStage","IYSurvivalPowerCount","IYSurvivalSurge"}) do
		workspace:GetAttributeChangedSignal(key):Connect(request)
	end
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(request)
	task.spawn(function()
		local fixtures = workspace:WaitForChild("IronYardSurvivalLights",15)
		if not fixtures then return end
		fixtures.DescendantAdded:Connect(function(object)
			paintLight(object,profiles[mood()])
		end)
		for _, object in ipairs(fixtures:GetDescendants()) do paintLight(object,profiles[mood()]) end
	end)
	refresh()
end
