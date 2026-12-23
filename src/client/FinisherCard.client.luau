-- IRON YARD / cosmetic winner card on RESULTS. Reads replicated state only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local MatchLanguage = require(Shared:WaitForChild("MatchLanguage"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "IronYardFinisher"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 28
gui.Parent = playerGui
local card = Instance.new("TextLabel")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.24)
card.Size = UDim2.new(0.7, 0, 0, 64)
card.BackgroundTransparency = 1
card.Font = Enum.Font.GothamBlack
card.TextScaled = true
card.TextColor3 = Color3.fromRGB(246, 241, 226)
card.Text = ""
card.Visible = false
card.Parent = gui
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 34
limit.Parent = card
local token = 0
local tween
local function hide()
    token += 1
    if tween then tween:Cancel() tween = nil end
    card.Visible = false
end
local function winnerIsLocal()
    local raw = Workspace:GetAttribute("IronYardFinalStandings")
    if typeof(raw) == "string" and raw ~= "" then
        local ok, parsed = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and typeof(parsed) == "table" then
            return parsed.winnerUserId == player.UserId
        end
    end
    return Workspace:GetAttribute("NeonMatchWinner") == player.DisplayName
end
local function present()
    if Workspace:GetAttribute("NeonMatchPhase") ~= "RESULTS" or not winnerIsLocal() then hide() return end
    local rangeSession = player:GetAttribute("IronYardRangeSession")
    if type(rangeSession) == "number" and rangeSession % 2 == 0 then hide() return end
    local item = Cosmetics.get(player:GetAttribute("IronYardFinisher"))
    if not item or item.slot ~= "Finisher" or Cosmetics.isDefault(item.id) then hide() return end
    local c = item.colors
    card.TextColor3 = Color3.fromRGB(c[1], c[2], c[3])
    card.Text = item.name .. "  ·  " .. MatchLanguage.text(player, "MATCH FINISHED")
    card.Visible = true
    token += 1
    local mine = token
    if tween then tween:Cancel() end
    tween = TweenService:Create(card, TweenInfo.new(0.25), { Position = UDim2.fromScale(0.5, 0.22) })
    tween:Play()
    task.delay(2.4, function()
        if token == mine then card.Visible = false end
    end)
end
Workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(function()
    if Workspace:GetAttribute("NeonMatchPhase") == "RESULTS" then task.defer(present) else hide() end
end)
player:GetAttributeChangedSignal("IronYardFinisher"):Connect(present)
Workspace:GetAttributeChangedSignal("IronYardFinalStandings"):Connect(present)
script.Destroying:Connect(function() hide() gui:Destroy() end)
