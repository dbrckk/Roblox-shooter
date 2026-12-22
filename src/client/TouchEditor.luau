-- Edit copies of the controls while the hub keeps combat inputs blocked.
local UIS=game:GetService("UserInputService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Layout=require(Shared.TouchLayout)
local Kit=require(Shared.OperatorKit)
local player=game.Players.LocalPlayer
local gold=Color3.fromRGB(248,183,77)
local teal=Color3.fromRGB(68,207,195)
local white=Color3.fromRGB(235,241,247)
local slate=Color3.fromRGB(46,66,79)
local ink=Color3.fromRGB(17,29,37)
local red=Color3.fromRGB(255,111,92)
return function(parent,nativeJump,t,done)
    local root=Instance.new("Frame")
    root.Name="TouchEditor"
    root.Size=UDim2.fromScale(1,1)
    root.BackgroundColor3=ink
    root.BackgroundTransparency=0.16
    root.Active=true
    root.Parent=parent
    local function label(value,color,button)
        local a=Instance.new(button and "TextButton" or "TextLabel")
        a.Text=value
        a.BackgroundColor3=color
        a.TextColor3=color==slate and white or ink
        a.BorderSizePixel=0
        a.Font=Enum.Font.GothamBold
        a.TextScaled=true
        a.Parent=root
        local limit=Instance.new("UITextSizeConstraint")
        limit.MaxTextSize=15
        limit.Parent=a
        return a
    end
    local function rect(a,r)
        a.Position=UDim2.fromOffset(r.x,r.y)
        a.Size=UDim2.fromOffset(r.w,r.h)
    end
    local cancel=label(t("Cancel","Annuler"),slate,true)
    local reset=label(t("Reset","Réinitialiser"),gold,true)
    local save=label(t("Save","Enregistrer"),teal,true)
    local status=label("",slate)
    local jump=label(t("Jump","Saut"),slate)
    local pads={}
    local drag,valid
    local values=Kit.decodePlacement(Kit.read(player,"Placement"))
    local left=Kit.read(player,"Hand")=="Left"
    local function draw()
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        local cell=math.floor(w/3)
        for i,b in ipairs({cancel,reset,save}) do
            rect(b,{x=(i-1)*cell+3,y=4,w=math.max(1,cell-6),h=42})
        end
        rect(status,{x=3,y=51,w=math.max(1,w-6),h=31})
        valid=w>=Layout.MIN_WIDTH and h>=Layout.MIN_HEIGHT
        if not valid then
            status.Text=t("Rotate the device","Tournez l’appareil")
            save.Interactable=false
            for _,pad in pairs(pads) do pad.Visible=false end
            jump.Visible=false
            return
        end
        local native=nativeJump()
        local bounds
        if native and native.Parent then
            local offset=native.AbsolutePosition-root.AbsolutePosition
            bounds={x=offset.X,y=offset.Y,w=native.AbsoluteSize.X,h=native.AbsoluteSize.Y}
            rect(jump,bounds)
        end
        jump.Visible=bounds~=nil
        local preset=player:GetAttribute("IronYardTouchSizePreset")
        local base=Layout.compute(w,h,table.find(Layout.PRESETS,preset) and preset or "STANDARD",bounds)
        valid=Layout.place(w,h,base,bounds,values)
        if left then Layout.swapAim(base) end
        for name,pad in pairs(pads) do
            pad.Visible=true
            rect(pad,base[name])
        end
        if drag and not valid then
            local pad=pads[drag.name]
            local r=base[drag.name]
            pad.Position=UDim2.fromOffset(math.clamp(drag.x-r.w/2,0,w-r.w),math.clamp(drag.y-r.h/2,88,h-r.h))
            pad.BackgroundColor3=red
        end
        save.Interactable=valid and not drag
        save.BackgroundColor3=save.Interactable and teal or slate
        status.Text=valid and t("Drag FIRE or AIM on the right","Déplacez TIR ou VISÉE à droite")
            or t("Blocked position · move or reset","Position bloquée · déplacez ou réinitialisez")
    end
    for _,name in ipairs(Layout.NAMES) do
        local movable=name=="Fire" or name=="Aim"
        local pad=label(name=="Fire" and t("FIRE","TIR") or name=="Aim" and t("AIM","VISÉE") or name:sub(1,3),
            movable and teal or slate,movable)
        pads[name]=pad
        if movable then
            pad.InputBegan:Connect(function(input)
                if drag or input.UserInputType~=Enum.UserInputType.Touch then return end
                local center=pad.AbsolutePosition+pad.AbsoluteSize/2
                drag={input=input,name=name,key=((name=="Fire")~=left) and 1 or 3,
                    dx=center.X-input.Position.X,dy=center.Y-input.Position.Y,old=table.clone(values)}
                save.Interactable=false
            end)
        end
    end
    local move=UIS.InputChanged:Connect(function(input)
        if not drag or input~=drag.input then return end
        local size=root.AbsoluteSize
        if size.X<Layout.MIN_WIDTH or size.Y<Layout.MIN_HEIGHT then return end
        drag.x=input.Position.X+drag.dx-root.AbsolutePosition.X
        drag.y=input.Position.Y+drag.dy-root.AbsolutePosition.Y
        values[drag.key]=math.clamp(math.round(1000*drag.x/size.X),1,1000)
        values[drag.key+1]=math.clamp(math.round(1000*drag.y/size.Y),1,1000)
        pads[drag.name].BackgroundColor3=teal
        draw()
    end)
    local release=UIS.InputEnded:Connect(function(input)
        if not drag or input~=drag.input then return end
        if not valid then values=drag.old end
        pads[drag.name].BackgroundColor3=teal
        drag=nil
        draw()
    end)
    cancel.Activated:Connect(function() done(nil) end)
    reset.Activated:Connect(function()
        if drag then return end
        values={0,0,0,0}
        draw()
    end)
    save.Activated:Connect(function()
        if drag then return end
        draw()
        if valid then done(table.concat(values,",")) end
    end)
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if drag then
            values=drag.old
            pads[drag.name].BackgroundColor3=teal
            drag=nil
        end
        draw()
    end)
    draw()
    return function()
        move:Disconnect()
        release:Disconnect()
        root:Destroy()
    end
end
