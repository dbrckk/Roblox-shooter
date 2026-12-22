-- Render only while a replicated smoke volume is streamed in. The veil
-- stays beneath the HUD and never consumes clicks or camera input.
local Tags=game:GetService("CollectionService")
local RunService=game:GetService("RunService")
local Smoke=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("SmokeVisibility"))
local overlay=Instance.new("ScreenGui")
overlay.Name="IronYardSmoke"
overlay.ResetOnSpawn=false
overlay.DisplayOrder=-10
overlay.ScreenInsets=Enum.ScreenInsets.None
overlay.Enabled=false
local veil=Instance.new("Frame")
veil.BackgroundColor3=Color3.fromRGB(105,115,123)
veil.Size=UDim2.fromScale(1,1)
veil.BorderSizePixel=0
veil.Active=false
veil.Parent=overlay
overlay.Parent=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local active={}
local render
local previous=0
local function update()
    local camera=workspace.CurrentCamera
    local amount=0
    if camera and workspace:GetAttribute("NeonMatchPhase")=="LIVE" then
        local eye=camera.CFrame.Position
        local epoch=workspace:GetAttribute("IronYardFireEpoch")
        for part in pairs(active) do
            if part.Parent and part:GetAttribute("SmokeEpoch")==epoch then
                amount=math.max(amount,Smoke.opacity(eye,part.Position))
            end
        end
    end
    if amount==previous then return end
    previous=amount
    veil.BackgroundTransparency=1-amount
    overlay.Enabled=amount>0
end
local function add(part)
    if not part:IsA("BasePart") then return end
    active[part]=true
    if not render then render=RunService.RenderStepped:Connect(update) end
end
local function remove(part)
    active[part]=nil
    if not next(active) and render then
        render:Disconnect()
        render=nil
        previous=0
        overlay.Enabled=false
    end
end
local added=Tags:GetInstanceAddedSignal(Smoke.TAG):Connect(add)
local removed=Tags:GetInstanceRemovedSignal(Smoke.TAG):Connect(remove)
for _,part in ipairs(Tags:GetTagged(Smoke.TAG)) do add(part) end
script.Destroying:Connect(function()
    added:Disconnect()
    removed:Disconnect()
    if render then render:Disconnect() end
    overlay:Destroy()
end)
