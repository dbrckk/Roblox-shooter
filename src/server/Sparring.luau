-- Optional 30-second sparring session. Opponent tracks the last observed
-- position so a sidestep can evade the shot. Damage is virtual.
local Service={}
local profiles={
    Rookie={speed=0.56,interval=2.2,lag=0.55},
    Regular={speed=0.9,interval=1.65,lag=0.36},
    Veteran={speed=1.29,interval=1.15,lag=0.21},
}
local function beam(a,b)
    local p=Instance.new("Part")
    p.Name="TrainingTracer"
    p.Anchored=true
    p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
    p.Size=Vector3.new(0.08,0.08,(a-b).Magnitude)
    p.Material=Enum.Material.Neon
    p.Color=Color3.fromRGB(255,111,55)
    p.CFrame=CFrame.lookAt((a+b)/2,b)
    p.Parent=workspace
    game:GetService("Debris"):AddItem(p,0.11)
end
function Service.start(player,room,dummies,current)
    local level=player:GetAttribute("KitTraining") or "Regular"
    local profile=profiles[level] or profiles.Regular
    local challenge={}
    room.challenge=challenge
    room.targets:ClearAllChildren()
    local life=player.Character
    local function valid()
        return current(player)==room and room.challenge==challenge and player.Character==life
            and life and life.Parent and life:FindFirstChild("Head") and life:FindFirstChild("HumanoidRootPart")
    end
    local start=os.clock()
    local nextShot,score,hp=2,0,100
    local target,aim,fireAt
    local params=RaycastParams.new()
    while valid() and os.clock()-start<30 and hp>0 do
        local elapsed=os.clock()-start
        if not target or target.Humanoid.Health<=0 then
            if target then score+=1 target:Destroy() end
            target=dummies.spar(room.targets,room.origin)
            params.FilterDescendantsInstances={target}
            aim=nil
            nextShot=elapsed+profile.interval
        end
        local pos=room.origin + Vector3.new(16*math.sin(elapsed*profile.speed),2.8,-19+10*math.cos(elapsed*0.52))
        local root=life.HumanoidRootPart
        local facing=Vector3.new(root.Position.X,2.8,root.Position.Z)
        if (pos-facing).Magnitude>0.01 then target:PivotTo(CFrame.lookAt(pos,facing)) end
        if elapsed>=nextShot and not aim then
            aim=root.Position
            fireAt=elapsed+profile.lag
            target.Head.Color=Color3.fromRGB(255,64,44)
        elseif aim and elapsed>=fireAt then
            local from=target.Head.Position
            local delta=aim-from
            if delta.Magnitude>0.1 then
                local hit=workspace:Raycast(from,delta.Unit*(delta.Magnitude+2),params)
                beam(from,hit and hit.Position or aim)
                if hit and hit.Instance:IsDescendantOf(life) then hp-=20 end
            end
            target.Head.Color=Color3.fromRGB(235,189,145)
            aim=nil
            nextShot=elapsed+profile.interval
        end
        local message=string.format("%s   ·   %ds   /   %d HP   ·   %d KO",level,math.ceil(30-elapsed),hp,score)
        if player:GetAttribute("IronYardSpar")~=message then player:SetAttribute("IronYardSpar",message) end
        task.wait(0.08)
    end
    if current(player)~=room or room.challenge~=challenge then return end
    room.challenge=nil
    room.targets:ClearAllChildren()
    dummies.populate(room.targets,room.origin)
    player:SetAttribute("IronYardSpar",nil)
    player:SetAttribute("IronYardSparResult",string.format("%s  /  %d KO  ·  %d HP",level,score,hp))
end
return Service
