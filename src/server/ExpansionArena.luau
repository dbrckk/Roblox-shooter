-- Symmetric competition halls. Only the active expansion hall is retained.
local World = require(script.Parent.WorldPbrMaterials)
local Plan = require(game.ReplicatedStorage.Shared.DuelSpawnPlan)
local Arena = {}
local current
local colors = {
    FOUNDRY = Color3.fromRGB(255,132,51),
    SKY = Color3.fromRGB(86,209,249),
    DOCK = Color3.fromRGB(69,225,171),
}
local steel = Color3.fromRGB(59,76,87)
local pale = Color3.fromRGB(184,197,196)
local gold = Color3.fromRGB(238,193,85)
-- World-space lane numbers stay fixed when the teams swap ends.
local function signage(part,face,width,height)
    local board=Instance.new("SurfaceGui")
    board.Name="Lane markings"
    board.Face=face
    board.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    board.CanvasSize=Vector2.new(width,height)
    board.AlwaysOnTop=false
    board.LightInfluence=0.35
    board.MaxDistance=115
    board.Parent=part
    return board
end
local function stencil(board,text,x,y,w,h,color)
    local label=Instance.new("TextLabel")
    label.Name="Stencil"
    label.BackgroundTransparency=1
    label.Position=UDim2.fromOffset(x,y)
    label.Size=UDim2.fromOffset(w,h)
    label.Font=Enum.Font.GothamBlack
    label.TextColor3=color
    label.TextScaled=true
    label.Text=text
    label.Parent=board
end
local lane=Plan.lane
function Arena.build(id)
    if current then current:Destroy() current = nil end
    local spec = Plan.halls[id]
    if not spec then return end
    local room = Instance.new("Model")
    room.Name = Plan.arenaLabel(id)
    room.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    local accent = colors[id]
    local function block(name,x,y,z,w,h,d,color,decor)
        local p = Instance.new("Part")
        p.Name, p.Anchored, p.Size = name, true, Vector3.new(w,h,d)
        p.Position = Vector3.new(spec.x+x,y,z)
        p.Material = decor and Enum.Material.Neon or Enum.Material.Metal
        p.Color = color
        p.CanTouch, p.CanCollide, p.CanQuery, p.CastShadow = false, not decor, not decor, not decor
        p.Parent = room
        return p
    end
    World.apply(block("Deck",0,-1,0,124,2,160,pale),"yard_asphalt")
    block("Roof",0,37,0,124,2,160,steel)
    for _,side in ipairs({-1,1}) do
        local tint = side == 1 and accent or gold
        block("End",0,18,79*side,124,36,2,steel)
        local wall=block("Side",61*side,18,0,2,36,160,steel)
        wall:SetAttribute("WallRunnable",true)
        local wallBoard=signage(wall,side==1 and Enum.NormalId.Left or Enum.NormalId.Right,1600,360)
        for _,x in ipairs({260,800,1340}) do
            stencil(wallBoard,lane(side),x-85,95,170,110,pale)
        end
        block("Home stripe",0,8,77.9*side,120,1,0.12,tint,true)
        block("Lane guide",46*side,0.035,0,0.45,0.05,142,accent,true)
        for z=-60,60,30 do
            block("Roof truss",30*side,34,z,60,2,1.8,pale)
            local light=block("Work light",28*side,32.9,z,42,0.15,0.6,tint,true)
            light:SetAttribute("IronYardLightFixture",true)
            light:SetAttribute("IronYardLightRole",id)
        end
        -- Architectural relief above the combat lanes, mirrored at both ends.
        if id=="FOUNDRY" then
            for i=-1,1 do
                block("Flue",i*27,24,76*side,9,23,3,steel,true).Material=Enum.Material.Metal
                for y=17,30,4 do block("Flue grille",i*27,y,74.4*side,7,0.55,0.18,accent,true) end
            end
        elseif id=="SKY" then
            block("Observation gallery",0,23,76*side,102,12,3,steel,true).Material=Enum.Material.Metal
            for i=-4,4 do
                local pane=block("Sky glass",i*11,23,74.4*side,10,8,0.16,accent,true)
                pane.Transparency=0.56
                block("Sill",i*11,19,74*side,10,0.45,0.9,pale,true)
            end
        else
            block("Hoist rail",0,29,71*side,115,3,4,gold,true).Material=Enum.Material.Metal
            for _,x in ipairs({-22,22}) do
                for _,d in ipairs({-2,2}) do
                    block("Hoist cable",x+d,23,71*side,0.28,12,0.28,steel,true).Material=Enum.Material.Metal
                end
                block("Spreader",x,17,71*side,8,2,3,gold,true).Material=Enum.Material.Metal
            end
        end
        local function cover(name,x,z,w,h,d)
            local p = block(name,x*side,h/2,z*side,w,h,d,steel)
            p:SetAttribute("MantleTarget",true)
            p:SetAttribute("WallRunnable",true)
            World.apply(p,"freight_steel")
            block("Edge",x*side,h-0.6,z*side,w+0.07,0.32,d+0.07,tint,true)
            return p
        end
        -- Offset barriers screen every starting line, with two outer exits.
        local screen=cover("Blast screen",0,44,62,9,3)
        local board=signage(screen,side==1 and Enum.NormalId.Back or Enum.NormalId.Front,992,144)
        stencil(board,"‹  "..lane(-side),18,33,180,88,tint)
        stencil(board,spec.name,240,39,512,66,pale)
        stencil(board,lane(side).."  ›",794,33,180,88,tint)
        cover("Flank",36,31,9,6,14)
        cover("Bay",-35,27,13,7,9)
        if id == "FOUNDRY" then
            cover("Kiln",15,0,16,19,19)
            for y=3,15,4 do block("Furnace band",15*side,y,0,16.1,0.45,19.1,accent,true) end
            cover("Casting bench",-9,23,14,4,8)
            cover("Press",45,-9,10,12,10)
        elseif id == "SKY" then
            cover("Lift",22,13,11,11,10)
            cover("Step",22,23,11,5,10)
            block("Sky bridge",16*side,10.5,0,32,1,9,pale)
            block("Landing",22*side,10.5,7*side,11,1,6,pale)
            block("Bridge light",16*side,10.5,4.55*side,32,0.3,0.08,tint,true)
            cover("Pylon",7,-5,6,16,6)
            cover("Cargo",45,2,10,6,18)
        else
            for _,c in ipairs({{11,8,26,10,9},{35,-11,11,10,26},{-9,28,16,5,8}}) do
                local container = cover("Container",table.unpack(c))
                container.Color = tint:Lerp(steel,0.55)
                for k=-4,4,2 do
                    block("Rib",(c[1]+k)*side,c[4]/2,(c[2]+c[5]/2)*side,0.25,c[4],0.25,pale,true)
                end
            end
        end
    end
    room.Parent, current = workspace, room
end
return Arena
