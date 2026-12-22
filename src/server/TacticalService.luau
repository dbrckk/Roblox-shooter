-- Server-simulated ballistic utility. No client origin, hit list or damage.
local RS=game:GetService("ReplicatedStorage")
local Cues=require(RS.Shared.TacticalCues)
local Smoke=require(RS.Shared.SmokeVisibility)
local Kit=require(RS.Shared.OperatorKit)
local Practice=require(RS.Shared.PracticeMode)
local Input=require(RS.Shared.ShotInputPolicy)
local Debris=game:GetService("Debris")
local Service={}
local active={}
local attempts=setmetatable({},{__mode="k"})
function Service.obscured(origin,delta)
    for cloud in pairs(active) do
        if cloud.Parent and Smoke.crosses(origin,delta,cloud.Position) then return true end
    end
    return false
end
local function orb(pos,radius,color)
    local p=Instance.new("Part")
    p.Name="Utility"
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.Shape=Enum.PartType.Ball
    p.Size=Vector3.one*radius*2
    p.Position,p.Color,p.Material=pos,color,Enum.Material.Neon
    p.Parent=workspace
    Debris:AddItem(p,8)
    return p
end
local function smoke(pos,epoch)
    local p=orb(pos+Vector3.yAxis*3,Smoke.RADIUS,Color3.fromRGB(105,115,123))
    p.Material=Enum.Material.SmoothPlastic
    p.Transparency=0.16
    local fog=Instance.new("Smoke")
    fog.Color=p.Color
    fog.Opacity,fog.Size,fog.RiseVelocity=0.88,19,1
    fog.Parent=p
    p:SetAttribute("SmokeEpoch",epoch)
    p:AddTag(Smoke.TAG)
    active[p]=true
    task.spawn(function()
        local expires=os.clock()+Smoke.SECONDS
        repeat task.wait(0.15) until os.clock()>=expires or workspace:GetAttribute("IronYardFireEpoch")~=epoch
            or workspace:GetAttribute("NeonMatchPhase")~="LIVE"
        active[p]=nil
        p:Destroy()
    end)
end
function Service.start(allowed,blast)
    local burst=Instance.new("RemoteEvent")
    burst.Name="IronYardDetonation"
    burst.Parent=RS
    local event=Instance.new("RemoteEvent")
    event.Name="IronYardThrow"
    event.OnServerEvent:Connect(function(player,dir,epoch)
        local now=os.clock()
        if now-(attempts[player] or -math.huge)<0.25 then return end
        attempts[player]=now
        if typeof(dir)~="Vector3" or not Input.validDirection(dir.X,dir.Y,dir.Z)
            or type(epoch)~="number" or workspace:GetAttribute("IronYardFireEpoch")~=epoch then return end
        local character=player.Character
        local head=character and character:FindFirstChild("Head")
        local function valid()
            return player.Parent and player.Character==character and head and head.Parent==character
                and workspace:GetAttribute("NeonMatchPhase")=="LIVE"
                and workspace:GetAttribute("IronYardFireEpoch")==epoch
                and not Practice.active(player) and allowed(player)
        end
        if not valid() or character:GetAttribute("UtilityEpoch")==epoch then return end
        require(script.Parent.SpawnService).clearProtection(character)
        character:SetAttribute("UtilityEpoch",epoch)
        local kind=Kit.read(player,"Utility"..Kit.read(player,"Slot"))
        local params=RaycastParams.new()
        params.FilterDescendantsInstances={character}
        local pos=head.Position
        local velocity=dir.Unit*94+Vector3.yAxis*26
        local color=kind=="Smoke" and Color3.fromRGB(80,202,202) or Color3.fromRGB(255,132,52)
        local shell=orb(pos,0.32,color)
        -- Anchor the fuse to throw time instead of accumulating scheduler delays.
        local start=os.clock()
        local lastBounce,count=-4,0
        for step=1,Cues.STEPS do
            local waitTime=Cues.waitForStep(step,os.clock()-start)
            if waitTime>0 then task.wait(waitTime) end
            if not valid() then shell:Destroy() return end
            velocity-=Vector3.yAxis*workspace.Gravity/Cues.HZ
            local ray=workspace:Raycast(pos,velocity/Cues.HZ,params)
            if ray then
                pos=ray.Position+ray.Normal*0.25
                local normalSpeed=velocity:Dot(ray.Normal)
                if Cues.bounce(-normalSpeed,step,lastBounce,count) then
                    burst:FireAllClients(pos,"Bounce",epoch)
                    lastBounce,count=step,count+1
                end
                velocity=(velocity-ray.Normal*2*normalSpeed)*0.36
            else pos+=velocity/Cues.HZ end
            shell.Position=pos
        end
        shell:Destroy()
        burst:FireAllClients(pos,kind,epoch)
        if kind=="Smoke" then smoke(pos,epoch) return end
        local found={}
        for _,piece in ipairs(workspace:GetPartBoundsInRadius(pos,18)) do
            local model=piece:FindFirstAncestorOfClass("Model")
            local root=model and model:FindFirstChild("HumanoidRootPart")
            if root and model~=character and not found[model] then
                found[model]=true
                local delta=root.Position-pos
                local distance=delta.Magnitude
                if distance<18 and distance>0 then
                    local hit=workspace:Raycast(pos,delta.Unit*(distance+1),params)
                    if hit and hit.Instance:IsDescendantOf(model) then
                        blast(player,hit,pos,math.round(78-3.5*distance))
                    end
                end
            end
        end
    end)
    event.Parent=RS
end
return Service
