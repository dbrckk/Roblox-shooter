-- IRON YARD / local F3 frame-time probe. Display only: no remotes, no server
-- calls, no gameplay reads. Reuses one label and updates twice per second.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Stats = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FrameTimeStats"))
local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "IronYardPerfProbe"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Name = "Readout"
label.AnchorPoint = Vector2.new(0, 1)
label.Position = UDim2.new(0, 10, 1, -10)
label.Size = UDim2.fromOffset(420, 26)
label.BackgroundColor3 = Color3.fromRGB(10, 14, 18)
label.BackgroundTransparency = 0.25
label.BorderSizePixel = 0
label.Font = Enum.Font.Code
label.TextSize = 14
label.TextColor3 = Color3.fromRGB(180, 220, 190)
label.TextXAlignment = Enum.TextXAlignment.Left
label.Text = ""
label.Parent = gui

local state = Stats.create(Stats.DEFAULT_CAPACITY)
local visible = false
local lastAt = os.clock()
local lastReadout = 0

local connection = RunService.Heartbeat:Connect(function()
    local now = os.clock()
    local dtMs = (now - lastAt) * 1000
    lastAt = now
    if not visible then return end
    Stats.push(state, dtMs)
    if now - lastReadout < 0.5 then return end
    lastReadout = now
    local summary = Stats.summary(state)
    local budget = Stats.budgetMs(touch)
    local ok = Stats.verdict(summary, touch)
    label.Text = string.format("P95 %.1f ms  P99 %.1f ms  MAX %.1f ms  %d f  target %.1f ms",
        summary.p95, summary.p99, summary.worst, summary.count, budget)
    label.TextColor3 = ok and Color3.fromRGB(150, 230, 170) or Color3.fromRGB(255, 170, 120)
end)

local inputConnection = UserInputService.InputBegan:Connect(function(input, used)
    if used or input.KeyCode ~= Enum.KeyCode.F3 then return end
    visible = not visible
    gui.Enabled = visible
    if visible then
        state = Stats.create(Stats.DEFAULT_CAPACITY)
        lastAt = os.clock()
        lastReadout = 0
        label.Text = "..."
    end
end)

script.Destroying:Connect(function()
    connection:Disconnect()
    inputConnection:Disconnect()
    if gui and gui.Parent then gui:Destroy() end
end)
