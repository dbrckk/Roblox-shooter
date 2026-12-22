-- The viewport owns the preview model and releases it on page changes.
return function(panel,visuals,weaponId)
    local viewport=Instance.new("ViewportFrame")
    viewport.Name="Turntable"
    viewport.Size=UDim2.fromOffset(540,191)
    viewport.Position=UDim2.fromOffset(20,72)
    viewport.BackgroundColor3=Color3.fromRGB(39,59,72)
    viewport.BorderSizePixel=0
    viewport.Ambient=Color3.fromRGB(152,175,195)
    viewport.LightColor=Color3.fromRGB(255,235,203)
    viewport.LightDirection=Vector3.new(-1,-1,0.3)
    viewport.Parent=panel
    local gun = visuals:previewModel(weaponId)
    gun.Parent = viewport
    local camera=Instance.new("Camera")
    camera.FieldOfView=29
    camera.Parent=viewport
    viewport.CurrentCamera=camera
    local frame,size=gun:GetBoundingBox()
    local angle = 0.16
    local zoom = 1
    local function rotate(delta, magnification)
        angle += delta
        zoom = magnification or zoom
        local direction = Vector3.new(math.cos(angle), 0.18, math.sin(angle)).Unit
        local facing = CFrame.lookAt(Vector3.zero, -direction)
        local vertical = math.tan(math.rad(camera.FieldOfView / 2))
        local horizontal = vertical * 540 / 191
        local radius = 0
        -- Fit every corner in camera space, including tall grips and end-on views.
        for x = -1, 1, 2 do
            for y = -1, 1, 2 do
                for z = -1, 1, 2 do
                    local corner = frame:VectorToWorldSpace(size * Vector3.new(x,y,z) * 0.5)
                    local view = facing:VectorToObjectSpace(corner)
                    local extent = math.max(math.abs(view.X)/horizontal, math.abs(view.Y)/vertical)
                    radius = math.max(radius, view.Z + math.max(0.6, extent * 1.12 / zoom))
                end
            end
        end
        camera.CFrame = CFrame.lookAt(frame.Position + direction * radius, frame.Position)
    end
    rotate(0)
    return rotate
end
