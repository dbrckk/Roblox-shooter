-- Stylized duty uniform. A fixed local diorama, independent of character streaming.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Finishes=require(Shared:WaitForChild("OperatorFinishes"))
local Objectives=require(Shared:WaitForChild("SessionObjectives"))
local function rgb(triple) return Color3.fromRGB(table.unpack(triple)) end

return function(panel,player,weapon)
    local level=player:GetAttribute("IronYardProgressLevel") or 1
    local finish=Finishes.equipped(level,player:GetAttribute("IronYardFinishPreference"),
        player:GetAttribute(Objectives.UNLOCKED_ATTRIBUTE))
    local trim,metal=rgb(finish.accent),rgb(finish.metal)
    local fabric,rubber=rgb(finish.fabric),rgb(finish.glove)
    local visor=Color3.fromRGB(73,219,218)
    local shell=Color3.fromRGB(32,47,58)
    local view=Instance.new("ViewportFrame")
    view.Name="OperatorBay"
    view.Size=UDim2.fromOffset(184,207)
    view.Position=UDim2.fromOffset(20,76)
    view.BorderSizePixel=0
    view.BackgroundColor3=Color3.fromRGB(39,61,73)
    view.Ambient=Color3.fromRGB(157,181,203)
    view.LightColor=Color3.fromRGB(255,235,202)
    view.LightDirection=Vector3.new(-1,-1,0.65)
    view.Parent=panel
    local model=Instance.new("Model")
    model.Name="Operator"
    model.Parent=view
    local function part(name,x,y,z,w,h,d,color,angle)
        local p=Instance.new("Part")
        p.Name=name
        p.Anchored=true
        p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
        p.CastShadow=false
        p.Material=Enum.Material.SmoothPlastic
        p.Size=Vector3.new(w,h,d)
        p.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,0,angle or 0)
        p.Color=color
        p.Parent=model
        return p
    end
    -- Front faces -Z. Keep the rear readable when the player turns the model.
    part("Jacket",0,3.04,0,1.58,1.79,0.86,fabric)
    part("Carrier",0,3.17,-0.43,1.46,1.27,0.25,metal)
    part("Stripe",0,3.52,-0.57,1.3,0.11,0.05,trim)
    part("Belt",0,2.22,0,1.68,0.26,1,rubber)
    part("Buckle",0,2.22,-0.54,0.37,0.22,0.1,trim)
    part("Pack",0,3.14,0.59,1.34,1.43,0.56,shell)
    part("Pack lid",0,3.56,0.89,1.22,0.41,0.09,metal)
    part("Beacon",0,3.57,0.95,0.47,0.09,0.04,visor)
    part("Collar",0,3.97,0,0.78,0.39,0.72,rubber)
    part("Helmet",0,4.59,0,1.28,1.08,1.15,metal)
    part("Crown",0,5.13,0,1.09,0.17,0.98,trim)
    part("Brow",0,4.93,-0.48,1.38,0.14,0.54,shell)
    part("Faceplate",0,4.57,-0.6,1.19,0.63,0.12,shell)
    part("Optics",0,4.69,-0.675,1.07,0.21,0.045,visor)
    part("Respirator",0,4.28,-0.62,0.62,0.32,0.26,rubber)
    for _,s in ipairs({-1,1}) do
        part("Ear guard",s*0.68,4.53,0,0.16,0.48,0.61,rubber)
        part("Pauldron",s*1.03,3.61,0,0.61,0.61,0.95,trim,s*0.12)
        part("Sleeve",s*1.09,3.12,0,0.49,0.81,0.67,fabric,s*0.11)
        part("Bracer",s*1.14,2.59,-0.1,0.52,0.56,0.64,metal)
        part("Glove",s*1.14,2.11,-0.16,0.48,0.46,0.56,rubber)
        part("Trouser",s*0.46,1.23,0,0.71,1.79,0.76,fabric,s*0.06)
        part("Knee guard",s*0.47,1.1,-0.39,0.55,0.55,0.2,metal)
        part("Boot",s*0.51,0.28,-0.12,0.76,0.55,1.06,rubber)
        part("Heel",s*0.51,0.1,-0.12,0.78,0.17,1.08,shell)
        part("Pouch",s*0.36,2.88,-0.62,0.57,0.53,0.24,shell)
        part("Flap",s*0.36,3.04,-0.77,0.59,0.19,0.09,trim)
    end
    -- Present a slung weapon across the carrier. Keep its longest axis
    -- inside the turntable and its sights below the respirator.
    local _, size = weapon:GetBoundingBox()
    local scale = math.min(1.15, 3.35 / size.Z, 1.18 / size.Y, 0.6 / size.X)
    weapon:ScaleTo(scale)
    local center = weapon:GetBoundingBox()
    weapon.WorldPivot = CFrame.new(center.Position)
    local tilt = math.rad(-24)
    local depth = 0.84 + size.X * scale / 2
    weapon:PivotTo(CFrame.new(0, 2.85, -depth) * CFrame.Angles(0, 0, tilt)
        * CFrame.Angles(0, -math.pi / 2, 0))
    weapon.Parent = view
    for _, side in ipairs({-1, 1}) do
        part("Sling",side*0.52,3.35,-0.83,0.12,1.24,0.08,rubber,side*0.23)
    end
    local camera=Instance.new("Camera")
    camera.FieldOfView=32
    camera.Parent=view
    view.CurrentCamera=camera
    local focus=Vector3.new(0,2.6,0)
    local yaw=0.37
    local function turn(step)
        yaw+=step
        camera.CFrame=CFrame.lookAt(focus+Vector3.new(10.7*math.sin(yaw),0.92,-10.7*math.cos(yaw)),focus)
    end
    turn(0)
    return turn,finish.name,level
end
