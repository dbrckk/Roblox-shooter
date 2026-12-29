-- Event-driven lobby and ballot. No input polling or render callbacks.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GS = game:GetService("GuiService")
local Kit = require(RS.Shared.OperatorKit)
local MatchLanguage = require(RS.Shared.MatchLanguage)
local editTouch = require(script.Parent:WaitForChild("TouchEditor"))
local showcase = require(script.Parent:WaitForChild("OperatorShowcase"))
local preview = require(script.Parent:WaitForChild("ArsenalPreview"))
local YardStyle = require(RS.Shared.YardStyle)
local HubNavigation = require(RS.Shared.HubNavigation)
local Weapons = require(RS.Shared.WeaponConfig)
local Shop = require(RS.Shared.Shop)
local Cosmetics = require(RS.Shared.Cosmetics)
local Cases = require(RS.Shared.Cases)
local Contracts = require(RS.Shared.Contracts)
local SeasonPass = require(RS.Shared.SeasonPass)
local Range = require(RS.Shared.PracticeMode)
local Maps = require(RS.Shared.DuelSpawnPlan)
local player = game.Players.LocalPlayer
local gui = player.PlayerGui
local ink = Color3.fromRGB(21,29,34)
local slate = Color3.fromRGB(44,59,65)
local pale = Color3.fromRGB(238,242,231)
local amber = Color3.fromRGB(251,187,86)
local cyan = Color3.fromRGB(125,217,217)
local function t(en,fr)
    return (Kit.read(player,"Language") or player.LocaleId:sub(1,2):upper()) == "FR" and fr or en
end
local function name(id)
    local def = Weapons.get(id)
    return def and (def.displayName:match("^(.-) | ") or def.displayName) or tostring(id)
end
local function rect(parent,class,x,y,w,h,color)
    local a = Instance.new(class)
    a.Position, a.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
    a.BackgroundColor3, a.BorderSizePixel = color, 0
    a.Parent = parent
    return a
end
local function text(parent,x,y,w,h,label,fg,bg,fn)
    local a = rect(parent,fn and "TextButton" or "TextLabel",x,y,w,h,bg or ink)
    a.Text,a.TextColor3,a.Font = label,fg,Enum.Font.GothamBold
    a.TextScaled=true
    a.TextWrapped=true
    local size=Instance.new("UITextSizeConstraint")
    size.MinTextSize, size.MaxTextSize = 9, h > 49 and 21 or 15
    size.Parent=a
    local pad=Instance.new("UIPadding")
    pad.PaddingLeft,pad.PaddingRight=UDim.new(0,7),UDim.new(0,7)
    pad.Parent=a
    if fn then
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,6)
        c.Parent=a
        a.Activated:Connect(fn)
    end
    return a
end
return function(hud,equip,practice,visuals,nativeJump)
    local remotes = require(RS.Shared.PrecisionNet).getRemotes(false)
    local kit = RS:WaitForChild("IronYardKit")
    local vote = RS:WaitForChild("IronYardArenaVote")
    local spar = RS:WaitForChild("IronYardSpar")
    local profileRemote = RS:WaitForChild("IronYardProfileAction")
    local collectionSlot = 1
    local modeNotice = ""
    local function requestMode(modeId)
        local remote = RS:FindFirstChild("IronYardRequestMode")
        if not remote then return end
        local ok, reply = pcall(function() return remote:InvokeServer(modeId) end)
        modeNotice = ok and tostring(reply) or "RETRY"
        show("base")
    end
    local function owned(id)
        if Cosmetics.isDefault(id) then return true end
        local list = "," .. (player:GetAttribute("IronYardOwned") or "") .. ","
        return string.find(list, "," .. id .. ",", 1, true) ~= nil
    end
    local function equipped(slot)
        return Cosmetics.get(player:GetAttribute("IronYard" .. slot)) or Cosmetics.get(Cosmetics.Defaults[slot])
    end
    local function claimableCount()
        local now=os.time()
        local ready=0
        local function scan(ids)
            for _,id in ipairs(ids) do
                local def=Contracts.get(id)
                local progress=player:GetAttribute("IronYardMission_"..id) or 0
                local claimed=player:GetAttribute("IronYardMissionClaimed_"..id)==true
                if def and progress>=def.target and not claimed then ready+=1 end
            end
        end
        scan(Contracts.forDay(Contracts.day(now)))
        scan(Contracts.forWeek(Contracts.week(now)))
        return ready
    end
    local layer = Instance.new("ScreenGui")
    layer.Name,layer.DisplayOrder,layer.ResetOnSpawn="Operations",55,false
    layer.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
    layer.Parent=gui
    local shade = rect(layer,"Frame",0,0,1,1,ink)
    shade.Size=UDim2.fromScale(1,1)
    shade.BackgroundTransparency=0.24
    shade.Visible=false
    shade.Active=true
    local panel=rect(shade,"Frame",0,0,580,382,ink)
    panel.AnchorPoint=Vector2.new(0.5,0.5)
    panel.Position=UDim2.fromScale(0.5,0.5)
    local scale=Instance.new("UIScale")
    scale.Parent=panel
    local page
    local masteryFrom = "career"
    local pendingTraining
    local trainingTimedOut
    local function deviceHint()
        local device = UIS:GetLastInputType().Name
        local gamepad = device:match("^Gamepad")
        if page == "arsenal" then
            if gamepad then return t("LT + ↑  ·  Throw utility", "LT + ↑  ·  Lancer la grenade") end
            if device == "Touch" then return t("Tap SMOKE or FRAG in combat", "En combat, touche FUMÉE ou FRAG") end
            return t("Slots 1 + 2 follow your kit   ·   G for utility","Touches 1 et 2 liées au kit   ·   G pour lancer")
        end
        local notice = player:GetAttribute("IronYardPracticeNotice")
        if notice then return MatchLanguage.text(player, notice) end
        if Range.active(player) then return t("Training range", "Stand de tir") end
        if workspace:GetAttribute("IronYardDedicatedDuel") then return t("Duel room", "Salle de duel") end
        if page == "home" and (player:GetAttribute("IronYardLifetimeXP") or 0) <= 0 then
            return t("NEW: play a round, earn SCRAP, spend it in BASE",
                "NOUVEAU : joue une manche, gagne du SCRAP, dépense-le dans BASE")
        end
        if page == "home" and #Players:GetPlayers() <= 1 then
            return t("SOLO · BOTS ACTIVE · H MENU · B BASE FOR MODES",
                "SEUL · BOTS ACTIFS · H MENU · B BASE POUR LES MODES")
        end
        if gamepad then return "SELECT  ·  Menu     /     R3  ·  Duels     /     X  ·  Base" end
        if device == "Touch" then return t("Tap DUELS to find a match", "Touche DUELS pour chercher une partie") end
        return t("H  ·  Open menu     /     V  ·  Duels     /     B  ·  Base","H  ·  Menu     /     V  ·  Duels     /     B  ·  Base")
    end
    UIS.LastInputTypeChanged:Connect(function()
        local hint = panel:FindFirstChild("DeviceHint")
        if hint and (page == "home" or page == "arsenal") then hint.Text = deviceHint() end
    end)
    local distances={5,25,75,115,200,500}
    local rangeIndex=1
    local previewIndex=1
    -- Discrete offsets from the authored camera pose, in degrees.
    local function trackView(scene, move)
        local degrees, zoom = 0, 1
        gui:SetAttribute("IronYardPreviewScene", scene.."/0/1x")
        return function(delta, magnification)
            move(delta, magnification)
            degrees = (degrees + math.round(math.deg(delta))) % 360
            zoom = magnification or zoom
            gui:SetAttribute("IronYardPreviewScene", scene.."/"..degrees.."/"..zoom.."x")
        end
    end
    local function fit()
        local v=layer.AbsoluteSize
        scale.Scale=math.clamp(math.min((v.X-10)/580,(v.Y-10)/382),0.1,1.25)
    end
    layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    local disposeEditor
    local function releaseEditor()
        if disposeEditor then disposeEditor() disposeEditor=nil end
        panel.Visible=true
    end
    local function close()
        releaseEditor()
        if page=="preview" or page=="home" then
            local view=panel:FindFirstChild(page=="home" and "OperatorBay" or "Turntable")
            if view then view:Destroy() end
        end
        page=nil
        pendingTraining=nil
        trainingTimedOut=nil
        gui:SetAttribute("IronYardPreviewScene", nil)
        shade.Visible=false
        if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(panel) then GS.SelectedObject=nil end
        gui:SetAttribute("IronYardHub",false)
    end
    local show
    local function openTraining()
        if not Range.active(player) then return end
        show("training")
        if page=="training" then remotes.LoadPracticeRecords:FireServer(Range.session(player)) end
    end
    local function read(k) return player:GetAttribute(k) or 0 end
    local function swatch(parent,itemId,x,y)
        local colors=Cosmetics.swatch(itemId)
        if not colors then return end
        for index,rgb in ipairs(colors) do
            local chip=rect(parent,"Frame",x+(index-1)*9,y,7,14,Color3.fromRGB(rgb[1],rgb[2],rgb[3]))
            chip.Name="Swatch"
            chip.ZIndex=6
        end
    end
    local function inVote()
        return workspace:GetAttribute("IronYardDedicatedDuel") and workspace:GetAttribute("NeonMatchPhase")=="COUNTDOWN"
            and workspace:GetAttribute("IronYardVote")
    end
    local function focus(a)
        if UIS:GetLastInputType().Name:match("Gamepad") then GS.SelectedObject=a end
    end
    show=function(which)
        if GS.MenuIsOpen or hud:isSettingsOpen() or gui:GetAttribute("IronYardDuelMenuOpen")
            or (workspace:GetAttribute("NeonMatchPhase")=="RESULTS" and not Range.active(player)) then return end
        local ballot=inVote()
        if ballot then which="vote" elseif which=="vote" then close() return end
        if which=="training" and not Range.active(player) then which="home" end
        local keep = page == which and GS.SelectedObject and GS.SelectedObject.Name
        releaseEditor()
        page=which
        gui:SetAttribute("IronYardPreviewScene", nil)
        for _,child in ipairs(panel:GetChildren()) do if child~=scale then child:Destroy() end end
        shade.Visible=true
        gui:SetAttribute("IronYardHub",true)
        rect(panel,"Frame",0,0,580,4,amber)
        local title = text(panel,18,13,418,47,"IRON YARD    /    "..which:upper(),amber)
        title.TextXAlignment=Enum.TextXAlignment.Left
        local first
        local function button(i,label,fn,primary)
            local home=which=="home"
            local width=home and 168 or 265
            local x=(home and 214 or 20)+(width+10)*((i-1)%2)
            local a=text(panel,x,76+66*math.floor((i-1)/2),width,55,label,
                primary and ink or pale,primary and amber or slate,fn)
            a.Name="Option"..i
            if not first or keep==a.Name then first=a end
            return a
        end
        local function footer(label) return text(panel,20,343,540,27,label,cyan) end
        if ballot then
            local fields=string.split(ballot,"|")
            local options=string.split(fields[2],",")
            local counts=string.split(fields[3],",")
            title.Text=t("CHOOSE THE ARENA","CHOISIS L’ARÈNE")
            local round=workspace:GetAttribute("NeonMatchRound")
            local exit=text(panel,451,16,108,38,t("TO FFA","VERS FFA"),pale,slate,function()
                remotes.ReturnToFfa:FireServer("COUNTDOWN",round)
            end)
            exit.Modal=true
            exit.Name="ExitVote"
            if keep==exit.Name then first=exit end
            for i,id in ipairs(options) do
                local mine=player:GetAttribute("IronYardMyVote")==fields[1].."|"..id
                local a=text(panel,20,70+(i-1)*86,540,72,Maps.arenaLabel(id).."     /     "..counts[i],
                    mine and ink or pale,mine and amber or slate,function() vote:FireServer(tonumber(fields[1]),id) end)
                a.Name="Arena"..i
                if not first or keep==a.Name then first=a end
            end
            footer(t("One vote per player  ·  Change until launch","Un vote par joueur  ·  Modifiable avant le départ"))
        else
            local back=text(panel,451,16,108,38,which=="home" and "×" or t("BACK","RETOUR"),pale,slate,function()
                if which=="home" then close() elseif which=="mastery" then show(masteryFrom) elseif which=="weekly" or which=="history" or which=="league" then show("career") elseif which=="preview" or which=="compare" then show("arsenal") elseif which=="base" then show("home") elseif which=="shop" or which=="collection" or which=="contracts" or which=="pass" or which=="leaderboard" or which=="cases" then show("base") else show("home") end
            end)
            back.Modal=true
            back.Name="HubBack"
            if keep==back.Name then first=back end
            local function cycle(i,label,k)
                local value=Kit.read(player,k) or (player.LocaleId:sub(1,2)=="fr" and "FR" or "EN")
                local translated={Copper="Cuivre",Standard="Standard",Right="Droite",Left="Gauche",Rookie="Débutant",Regular="Normal",Veteran="Vétéran",
                    Smoke="Fumée",Ivory="Ivoire",Lime="Citron",Rose="Rose"}
                local display=name(value)
                button(i,label.."    /    "..t(display,translated[value] or display).."   ›",function()
                    local list=Kit.choices[k]
                    kit:FireServer(k,list[(table.find(list,value) or 0)%#list+1])
                end)
            end
            if which=="home" then
                title.Text = "IRON YARD"
                title.Size = UDim2.fromOffset(184,47)
                local weaponId = visuals.currentWeaponId or Kit.read(player,"Main"..Kit.read(player,"Slot"))
                local count = read("RecordMaster"..weaponId)
                local tier, goal = YardStyle.finish(count)
                local reward = goal and YardStyle.finish(goal) or tier
                local caption = name(weaponId).."   ›   "..t(reward[2],reward[3])
                local progress = goal and (count.." / "..goal) or "★ MAX"
                local mastery = text(panel,214,13,222,39,caption.."   "..progress,cyan,slate,function()
                    masteryFrom="home"
                    show("mastery")
                end)
                mastery.Name = "NextFinish"
                if keep == mastery.Name then first = mastery end
                local track = rect(panel,"Frame",214,54,222,5,slate)
                local lower = tier and tier[1] or 0
                local ratio = goal and (count-lower)/(goal-lower) or 1
                rect(track,"Frame",0,0,math.round(222*ratio),5,amber)
                local turn,finish,level=showcase(panel,player,visuals:previewModel(weaponId))
                turn = trackView("HOME/"..weaponId, turn)
                local left=text(panel,20,287,43,42,"‹",pale,slate,function() turn(-math.pi/4) end)
                local right=text(panel,161,287,43,42,"›",pale,slate,function() turn(math.pi/4) end)
                left.Name,right.Name="TurnLeft","TurnRight"
                if keep==left.Name then first=left elseif keep==right.Name then first=right end
                text(panel,63,287,98,42,t("LV ","NIV ")..level.."\n"..finish,cyan)
                local resume = Range.active(player) or workspace:GetAttribute("IronYardMatchMode")=="DUEL"
                button(1,resume and t("RESUME","REPRENDRE") or t("PLAY FFA","JOUER EN FFA"),close,true)
                if Range.active(player) then
                    local drill=Range.drill(player)
                    local busy=player:GetAttribute("IronYardSpar") or (drill and not drill.finished)
                    button(2,busy and t("RESUME","REPRENDRE") or t("SPARRING  /  AI","DUEL  /  IA"),function()
                        close()
                        if not busy then spar:FireServer(Range.session(player)) end
                    end)
                elseif workspace:GetAttribute("IronYardDedicatedDuel") then
                    cycle(2,t("UTILITY","TACTIQUE"),"Utility"..Kit.read(player,"Slot"))
                else
                    button(2,"DUELS    1v1  /  2v2",function()
                        close()
                        gui:SetAttribute("IronYardOpenDuels",os.clock())
                    end)
                end
                button(3,workspace:GetAttribute("IronYardDedicatedDuel") and t("MASTERY","MAÎTRISE") or t("TRAINING","ENTRAÎNEMENT"),function()
                    if workspace:GetAttribute("IronYardDedicatedDuel") then
                        masteryFrom="home"
                        show("mastery")
                    elseif Range.active(player) then
                        openTraining()
                    else
                        practice()
                    end
                end)
                button(4,t("ARSENAL","ARSENAL"),function() show("arsenal") end)
                button(5,t("CAREER","CARRIÈRE"),function() show("career") end)
                button(6,t("CONTROLS","COMMANDES"),function() show("controls") end)
                button(7,t("SETTINGS","PARAMÈTRES"),function() close() hud:setSettingsOpen(true) end)
                cycle(8,"LANG","Language")
                local ready=claimableCount()
                local baseLabel=string.format("%s   /   %d SCRAP",t("STORE · COLLECTION · CONTRACTS · PASS","BOUTIQUE · COLLECTION · CONTRATS · PASSE"),read("IronYardScrap"))
                if ready>0 then baseLabel..=string.format("   ·   %d %s",ready,t("READY","À RÉCLAMER")) end
                local baseButton = text(panel,20,343,540,32,baseLabel,
                    pale,slate,function() show("base") end)
                baseButton.Name = "HubBase"
                footer(deviceHint()).Name = "DeviceHint"
            elseif which=="training" then
                title.Text=t("30-SECOND DRILLS","DÉFIS DE 30 SECONDES")
                local mode=Range.drillMode(player)
                local drill=Range.drill(player)
                local busy=player:GetAttribute("IronYardSpar") or (drill and not drill.finished)
                local function request(start, id)
                    if pendingTraining or not Range.active(player) or page~="training" then return end
                    local current=Range.drill(player)
                    if player:GetAttribute("IronYardSpar") or (current and not current.finished) then return end
                    local session=Range.session(player)
                    local previous=current and current.id or 0
                    if start then id=Range.drillMode(player) end
                    local token={session=session, mode=id, previous=previous, start=start}
                    pendingTraining=token
                    trainingTimedOut=nil
                    show("training")
                    if start then
                        remotes.StartPracticeDrill:FireServer(session,previous,id)
                    else
                        remotes.SelectPracticeDrill:FireServer(session,id)
                    end
                    task.delay(3,function()
                        if pendingTraining~=token then return end
                        pendingTraining=nil
                        trainingTimedOut=true
                        if page=="training" then show(page) end
                    end)
                end
                for index,id in ipairs(Range.DRILL_MODES) do
                    local selected=id==mode
                    local best,status=Range.drillBest(player,id)
                    local summary=best and string.format(t("%d down · %d%%","%d cibles · %d %%"),
                        best.targetsDown,Range.accuracy(best.shots,best.hits))
                        or status=="LOAD_RETRY" and t("Record unavailable","Record indisponible")
                        or (status=="READY" or status=="STUDIO") and t("No record","Aucun record")
                        or t("Loading…","Chargement…")
                    local action
                    if not busy and not pendingTraining and not selected then
                        action=function() request(false,id) end
                    end
                    local tile=text(panel,20+182*((index-1)%3),73+67*math.floor((index-1)/3),176,61,
                        MatchLanguage.text(player,Range.drillLabel(id)).."\n"..summary,
                        selected and ink or pale,selected and amber or slate,action)
                    tile.Name="Drill"..id
                    if action and (not first or keep==tile.Name) then first=tile end
                end
                local launchLabel=busy and t("RESUME","REPRENDRE")
                    or pendingTraining and t("WAITING…","EN ATTENTE…")
                    or t("START · ","LANCER · ")..MatchLanguage.text(player,Range.drillLabel(mode))
                local launchAction
                if busy then launchAction=close
                elseif not pendingTraining then launchAction=function() request(true) end end
                local startButton=text(panel,20,280,265,54,launchLabel,ink,amber,launchAction)
                startButton.Name="StartTraining"
                local exit=text(panel,295,280,265,54,t("BACK TO FFA","RETOUR FFA"),pale,slate,practice)
                exit.Name="LeaveTraining"
                if keep==exit.Name then first=exit
                elseif launchAction and (not keep or keep==startButton.Name or keep=="Drill"..mode or not first) then
                    first=startButton
                elseif not first then first=exit end
                local lastScore=drill and drill.finished and (
                    t("Last · ","Dernier · ")..MatchLanguage.text(player,Range.drillLabel(drill.mode)).." · "
                    ..Range.drillReadout(drill,function(key) return MatchLanguage.text(player,key) end))
                footer(trainingTimedOut and t("Request unconfirmed · Try again","Demande non confirmée · Réessaie")
                    or lastScore
                    or t("Most targets wins · Accuracy breaks ties","Cibles détruites · La précision départage les égalités"))
            elseif which=="arsenal" then
                local slot=Kit.read(player,"Slot")
                cycle(1,t("KIT","ÉQUIPEMENT"),"Slot")
                cycle(2,t("PRIMARY","PRINCIPALE"),"Main"..slot)
                cycle(3,t("SECONDARY","SECONDAIRE"),"Side"..slot)
                cycle(4,t("UTILITY","TACTIQUE"),"Utility"..slot)
                local main=Kit.read(player,"Main"..slot)
                button(5,t("EQUIP","ÉQUIPER").."  ·  "..name(main),function() close() equip(main) end,true)
                button(6,t("MELEE  /  KNIFE","CONTACT  /  COUTEAU"),function() close() equip("Knife") end)
                button(7,t("3D ARSENAL","ARSENAL 3D"),function()
                    previewIndex = table.find(Weapons.All,main) or 1
                    show("preview")
                end)
                button(8,t("COMPARE","COMPARER"),function() show("compare") end)
                local finishes=text(panel,374,343,186,32,t("FINISHES","FINITIONS"),ink,amber,function()
                    masteryFrom="arsenal"
                    show("mastery")
                end)
                finishes.Name="ArsenalFinishes"
                if keep==finishes.Name then first=finishes end
                text(panel,20,343,345,29,deviceHint(),cyan).Name="DeviceHint"
            elseif which=="compare" then
                title.Text=t("MAX DAMAGE","DÉGÂTS MAX.")
                local distance=distances[rangeIndex]
                local slot=Kit.read(player,"Slot")
                local main,side=Kit.read(player,"Main"..slot),Kit.read(player,"Side"..slot)
                local function row(i,values,color)
                    local x=20
                    for column,width in ipairs({124,82,82,82,78,82}) do
                        text(panel,x,65+i*28,width,26,tostring(values[column]),color,i%2==0 and ink or slate)
                        x+=width+2
                    end
                end
                row(0,{t("WEAPON","ARME"),t("BODY","CORPS"),t("HEAD","TÊTE"),t("RPM","T/MIN"),t("MAG","CHARG."),t("RANGE","PORTÉE")},cyan)
                local n=0
                for _,id in ipairs(Weapons.All) do
                    if id=="Knife" then continue end
                    n+=1
                    local def=Weapons.get(id)
                    local body=Weapons.shotCeiling(def,distance,false)
                    local head=Weapons.shotCeiling(def,distance,true)
                    row(n,{name(id),body>0 and body or "—",head>0 and head or "—",
                        math.round(60/def.fireCooldown),def.magazineSize,def.range},
                        (id==main or id==side) and amber or pale)
                end
                first=text(panel,20,293,540,42,"DISTANCE    /    "..distance.." STUDS    ›",ink,amber,function()
                    rangeIndex=rangeIndex%#distances+1
                    show("compare")
                end)
                first.Name="Distance"
                footer(t("All pellets hit  ·  Gold = kit  ·  — out of range","Tous les plombs touchent  ·  Or = kit  ·  — hors portée"))
            elseif which=="preview" then
                local id = Weapons.All[previewIndex]
                title.Text = name(id).."   /   "..previewIndex.." · "..#Weapons.All
                local rotate = preview(panel, visuals, id)
                rotate = trackView("ARSENAL/"..id, rotate)
                local function browse(step)
                    previewIndex = (previewIndex - 1 + step) % #Weapons.All + 1
                    show("preview")
                end
                local function control(key, x, width, label, action)
                    local item = text(panel,x,274,width,55,label,pale,slate,action)
                    item.Name = key
                    if not first or keep == key then first = item end
                    return item
                end
                control("Previous",20,60,"‹",function() browse(-1) end)
                control("Left",86,78,"−30°",function() rotate(-math.pi/6) end)
                local zoomed = false
                local zoom
                zoom = control("Zoom",170,75,"1×",function()
                    zoomed = not zoomed
                    zoom.Text = zoomed and "1.5×" or "1×"
                    rotate(0,zoomed and 1.5 or 1)
                end)
                control("Right",251,78,"+30°",function() rotate(math.pi/6) end)
                local equipped = id == visuals.currentWeaponId
                local action = control("Equip",335,159,equipped and t("INSPECT","INSPECTER") or t("EQUIP","ÉQUIPER"),function()
                    close()
                    if id == visuals.currentWeaponId then visuals:inspect() else equip(id) end
                end)
                local locked = Range.lockedDrillWeapon(player)
                if locked and locked ~= id then
                    action.Text = t("DRILL LOCK", "DÉFI EN COURS")
                    action.Interactable = false
                    action.Selectable = false
                else
                    action.BackgroundColor3, action.TextColor3 = amber, ink
                end
                control("Next",500,60,"›",function() browse(1) end)
                footer(t("‹  ›  Change weapon    ·    ±30°  Rotate","‹  ›  Changer d’arme    ·    ±30°  Tourner"))
            elseif which=="career" then
                title.Text=t("CAREER","CARRIÈRE").."   /   "..read("IronYardLifetimeXP").." XP"
                local shots=read("RecordShots")
                local kills=read("RecordweekKills")
                if read("Recordweek")~=Kit.week(os.time()) then kills=0 end
                local total=read("RecordMasterFrag")
                for _,id in ipairs(Weapons.All) do total+=read("RecordMaster"..id) end
                local lines={
                    {t("VICTORIES","VICTOIRES"),read("IronYardLifetimeVictories")},
                    {t("ELIMINATIONS","ÉLIMINATIONS"),read("IronYardLifetimeEliminations")},
                    {t("ACCURACY","PRÉCISION"),math.round(100*read("RecordHits")/math.max(1,shots)).."%"},
                    {"K/D",string.format("%.2f",total/math.max(1,read("RecordDeaths")))},
                    {t("BEST STREAK","MEILLEURE SÉRIE"),read("RecordBest")},
                    {t("WEEKLY","SEMAINE"),math.min(30,kills).." / 30"},
                }
                for i,row in ipairs(lines) do
                    text(panel,20+275*((i-1)%2),76+66*math.floor((i-1)/2),265,55,row[1].."   "..row[2],pale,slate)
                end
                button(7,t("MASTERY","MAÎTRISE"),function() masteryFrom="career" show("mastery") end,true)
                button(8,t("HISTORY","HISTORIQUE"),function() show("history") end)
                local weekly = text(panel,20,338,265,36,t("WEEKLY GOALS","DÉFIS HEBDO"),amber,slate,function()
                    show("weekly")
                end)
                weekly.Name = "Weekly"
                if RS:FindFirstChild("IronYardRanked") then
                    text(panel,295,338,265,36,t("RANKED 1v1","CLASSÉ 1v1"),pale,slate,function() show("league") end)
                else
                    text(panel,295,338,265,36,t("30 weekly eliminations","30 éliminations par semaine"),cyan)
                end
            elseif which=="weekly" then
                title.Text = t("WEEKLY GOALS","DÉFIS HEBDO")
                first = back
                local current = read("Recordweek") == Kit.week(os.time())
                local descriptions = {
                    t("Eliminations","Éliminations"),
                    t("Wins excluding forfeits","Victoires hors forfaits"),
                    t("Matches at 50%+ · 10 shots min.","Matchs à 50 % ou plus · 10 tirs min."),
                }
                for i,goal in ipairs(Kit.WeeklyGoals) do
                    local count = current and read("Record"..goal.key) or 0
                    local y = 77 + (i-1)*86
                    local badge = player:GetAttribute("Record"..goal.badge) and "★ " or "☆ "
                    text(panel,20,y,202,68,badge..goal.label,amber,slate)
                    text(panel,226,y,334,68,descriptions[i].."\n"..math.min(count,goal.target).." / "..goal.target,pale,slate)
                    rect(panel,"Frame",20,y+69,math.round(540*math.min(count/goal.target,1)),4,cyan)
                end
                footer(t("Monday UTC reset · Earned badges stay","Lundi UTC · Badges acquis conservés"))
            elseif which=="history" then
                first=back
                title.Text=t("LAST 5 MATCHES","5 DERNIERS MATCHS")
                local history=player:GetAttribute("RecordHistory") or ""
                if history=="" then
                    text(panel,20,150,540,54,t("No matches yet","Aucun match enregistré"),cyan)
                end
                for i,row in ipairs(string.split(history,"|")) do
                    local f=string.split(row,",")
                    if #f~=6 and #f~=8 then continue end
                    local label=f[5]=="W" and t("WIN","VICTOIRE") or f[5]=="D" and t("DRAW","ÉGALITÉ") or t("LOSS","DÉFAITE")
                    local y=74+(i-1)*53
                    text(panel,20,y,156,46,label,f[5]=="W" and amber or pale,slate)
                    local place = f[1].."   /   "..(f[1]=="FFA" and "IRON YARD" or Maps.arenaLabel(f[2]))
                    local hits, shots = tonumber(f[7]), tonumber(f[8])
                    if hits and shots and shots > 0 then
                        place ..= string.format("\n%d%%  ·  %d/%d %s",math.round(100*hits/shots),hits,shots,t("hits","touches"))
                    end
                    text(panel,180,y,236,46,place,pale,slate)
                    local suffix=f[6]=="FORFEIT" and t("  FF","  FORFAIT") or ""
                    text(panel,420,y,140,46,f[3].." – "..f[4]..suffix,cyan,slate)
                end
                footer(t("FFA · Kills / deaths     Duel · Rounds won / lost","FFA · Éliminations / morts     Duel · Manches gagnées / perdues"))
            elseif which=="league" then
                title.Text=player:GetAttribute("LeagueDivision") or "…"
                text(panel,20,78,540,62,"ELO   /   "..read("LeagueElo"),amber,slate)
                text(panel,20,150,540,44,player:GetAttribute("LeagueHistory") or "",cyan)
                first=back
                if player:GetAttribute("LeagueElo") and not Range.active(player) and not workspace:GetAttribute("IronYardDedicatedDuel")
                    and not player:GetAttribute("IronYardDuelReady") then
                    button(5,t("JOIN RANKED","JOUER CLASSÉ"),function() close() RS.IronYardRanked:FireServer() end,true)
                end
                footer(player:GetAttribute("LeagueTitle") or t("10 placement matches","10 matchs de placement"))
            elseif which=="base" then
                title.Text=t("YARD BASE","BASE YARD").."   /   "..read("IronYardScrap").." SCRAP"
                button(1,t("CONTRACTS","CONTRATS"),function() show("contracts") end,true)
                button(2,t("YARD PASS","PASSE YARD"),function() show("pass") end)
                button(3,t("SHOP","BOUTIQUE"),function() show("shop") end)
                button(4,t("COLLECTION","COLLECTION"),function() show("collection") end)
                local soloNow = #Players:GetPlayers() <= 1
                button(5, soloNow and t("NEXT MODE  ·  FFA (SOLO VS AI)", "PROCHAIN MODE  ·  FFA (SOLO VS IA)")
                    or t("NEXT MODE  ·  FREE-FOR-ALL", "PROCHAIN MODE  ·  MÊLÉE GÉNÉRALE"), function()
                    requestMode("FFA")
                end)
                button(6, soloNow and t("NEXT MODE  ·  GUN GAME (SOLO VS AI)", "PROCHAIN MODE  ·  GUN GAME (SOLO VS IA)")
                    or t("NEXT MODE  ·  GUN GAME", "PROCHAIN MODE  ·  GUN GAME"), function()
                    requestMode("GUN_GAME")
                end)
                button(7,t("RANKED LEADERBOARD","CLASSEMENT CLASSÉ"),function() show("leaderboard") end)
                button(8,t("CASES","CAISSES"),function() show("cases") end)
                local baseFooter = MatchLanguage.text(player, player:GetAttribute("IronYardProfileNotice")
                    or player:GetAttribute("IronYardProfileStatus") or "")
                    .. (modeNotice ~= "" and ("   ·   "..MatchLanguage.text(player, modeNotice)) or "")
                if soloNow then baseFooter ..= "   ·   " .. t("SOLO · BOTS ACTIVE", "SEUL · BOTS ACTIFS") end
                local pendingVote = workspace:GetAttribute("IronYardModeVote")
                if type(pendingVote) == "string" and pendingVote ~= "" then
                    baseFooter ..= "   ·   " .. t("MODE VOTE ", "VOTE MODE ") .. pendingVote
                end
                footer(baseFooter)
            elseif which=="shop" then
                first=back
                title.Text=t("DAILY SHOP","BOUTIQUE DU JOUR").."   /   "..read("IronYardScrap").." SCRAP"
                for i,offer in ipairs(Shop.offers(os.time())) do
                    local item=Cosmetics.get(offer.itemId)
                    local label=owned(item.id) and t("OWNED","ACQUIS") or (offer.price.." SCRAP")
                    button(i,item.name.."   /   "..label,function()
                        if not owned(item.id) then profileRemote:FireServer("buy",item.id) end
                    end,i==1 and not owned(item.id))
                    swatch(panel,item.id,20+275*((i-1)%2)+232,76+66*math.floor((i-1)/2)+20)
                end
                preview(panel,visuals,"AssaultRifle",{y=204,h=130})
                footer(MatchLanguage.text(player, player:GetAttribute("IronYardProfileNotice") or "").."   ·   "
                    ..t("Resets 00:00 UTC","Renouvelé à 00:00 UTC"))
            elseif which=="collection" then
                local slot=Cosmetics.Slots[collectionSlot]
                title.Text=t("COLLECTION","COLLECTION").."   /   "..slot:upper()
                for i,item in ipairs(Cosmetics.forSlot(slot)) do
                    if i>8 then break end
                    local active=equipped(slot).id==item.id
                    local label=item.name.."   /   "..(active and t("EQUIPPED","ÉQUIPÉ")
                        or owned(item.id) and t("EQUIP","ÉQUIPER") or (item.price.." SCRAP"))
                    button(i,label,function()
                        if owned(item.id) then profileRemote:FireServer("equip",slot,item.id) end
                    end,active)
                    swatch(panel,item.id,20+275*((i-1)%2)+232,76+66*math.floor((i-1)/2)+20)
                end
                local more=text(panel,20,343,540,27,t("CHANGE SLOT  ›","CHANGER D’EMPLACEMENT  ›"),pale,slate,function()
                    collectionSlot=collectionSlot%#Cosmetics.Slots+1
                    show("collection")
                end)
                more.Name="CollectionSlot"
                if keep==more.Name then first=more end
                preview(panel,visuals,"AssaultRifle",{y=204,h=130})
            elseif which=="contracts" then
                title.Text=t("CONTRACTS","CONTRATS").."   /   "..read("IronYardScrap").." SCRAP"
                local now=os.time()
                first=back
                local row=0
                local function list(period,ids)
                    for _,id in ipairs(ids) do
                        row+=1
                        if row>8 then break end
                        local def=Contracts.get(id)
                        local progress=player:GetAttribute("IronYardMission_"..id) or 0
                        local claimed=player:GetAttribute("IronYardMissionClaimed_"..id)==true
                        local done=progress>=def.target
                        local tag=period=="daily" and t("DAILY","QUOTIDIEN") or t("WEEKLY","HEBDO")
                        local defLabel=t(def.label.en,def.label.fr)
                        local label=tag.."  ·  "..defLabel.."  "..math.min(progress,def.target).."/"..def.target
                            .."   ·   +"..def.reward.." SCRAP"
                            ..(claimed and ("   ·   "..t("CLAIMED","RÉCLAMÉ")) or "")
                        local b=button(row,label,function()
                            if done and not claimed then profileRemote:FireServer("claim",period,id) end
                        end,done and not claimed)
                        b.Name="Contract_"..id
                    end
                end
                list("daily",Contracts.forDay(Contracts.day(now)))
                list("weekly",Contracts.forWeek(Contracts.week(now)))
                footer(MatchLanguage.text(player, player:GetAttribute("IronYardProfileNotice") or "")
                    .."   ·   "..t("Daily resets 00:00 UTC · Weekly Monday UTC","Quotidiens 00:00 UTC · Hebdo lundi UTC"))
            elseif which=="pass" then
                local tier=read("IronYardPassTier")
                local xp=read("IronYardPassXP")
                title.Text=t("YARD PASS","PASSE YARD").."   /   "..t("TIER","PALIER").." "..tier.." · "..xp.." XP"
                local claimed=(","..(player:GetAttribute("IronYardPassClaimed") or "")..",")
                local start=math.clamp(tier-3,1,math.max(1,SeasonPass.MAX_TIER-7))
                for i=1,8 do
                    local tNo=start+i-1
                    if tNo>SeasonPass.MAX_TIER then break end
                    local reward=SeasonPass.reward(tNo)
                    local unlocked=tier>=tNo
                    local isClaimed=string.find(claimed,","..tNo..",",1,true)~=nil
                    local textReward=reward.kind=="scrap" and ("+"..reward.amount.." SCRAP")
                        or (Cosmetics.get(reward.itemId) and Cosmetics.get(reward.itemId).name or "?")
                    local b=button(i,t("TIER","PALIER").." "..tNo.."   /   "..textReward
                        ..(isClaimed and ("   ·   "..t("CLAIMED","RÉCLAMÉ")) or ""),function()
                        if unlocked and not isClaimed then profileRemote:FireServer("pass",tNo) end
                    end,unlocked and not isClaimed)
                    b.Name="PassTier"..tNo
                end
                footer(MatchLanguage.text(player, player:GetAttribute("IronYardProfileNotice") or "")
                    .."   ·   "..t("Tiers come from contracts and matches","Paliers gagnés par contrats et parties"))
            elseif which=="cases" then
                first=back
                title.Text=t("CASES","CAISSES").."   /   "..read("IronYardScrap").." SCRAP"
                local crateIds={"SalvageCrate","FoundryCrate"}
                for i,id in ipairs(crateIds) do
                    local def=Cases.get(id)
                    local b=button(i,def.name.."   /   "..def.price.." SCRAP   /   "..t("OPEN","OUVRIR"),function()
                        profileRemote:FireServer("open",id)
                    end,i==1)
                    b.Name="Case_"..id
                end
                local last=Cosmetics.get(player:GetAttribute("IronYardLastCaseItem"))
                local lastText=t("No case opened yet","Aucune caisse ouverte pour l'instant")
                if last then
                    local dup=player:GetAttribute("IronYardLastCaseDuplicate")==true
                    lastText=t("LAST OPEN","DERNIER TIRAGE").." : "..last.name
                        ..(dup and t("   ·   DUPLICATE REFUNDED","   ·   DOUBLON REMBOURSÉ") or "")
                    swatch(panel,last.id,500,166)
                end
                text(panel,20,150,460,44,lastText,pale,slate)
                preview(panel,visuals,"AssaultRifle",{y=204,h=130})
                footer(t("Duplicates are refunded in SCRAP","Les doublons sont remboursés en SCRAP").."   ·   "
                    ..MatchLanguage.text(player, player:GetAttribute("IronYardProfileNotice") or ""))
            elseif which=="leaderboard" then
                first=back
                title.Text=t("RANKED TOP 10","TOP 10 CLASSÉ")
                local remote=RS:FindFirstChild("IronYardLeaderboard")
                local rows={}
                if remote then
                    local ok,entries=pcall(function() return remote:InvokeServer(10) end)
                    if ok and type(entries)=="table" then rows=entries end
                end
                if #rows==0 then
                    text(panel,20,76,540,55,t("No ranked results yet","Aucun résultat classé"),pale,slate)
                else
                    for i,row in ipairs(rows) do
                        if i>8 then break end
                        text(panel,20,68+(i-1)*34,540,30,
                            string.format("#%d   %s   ·   %d",row.rank,tostring(row.name),row.elo),pale,slate)
                    end
                end
                footer(t("Refreshes with ranked matches","Mis à jour avec les matchs classés"))
            elseif which=="mastery" then
                title.Text=t("WEAPON MASTERY","MAÎTRISE DES ARMES")
                for i,id in ipairs(Weapons.All) do
                    local n=read("RecordMaster"..id)
                    local tier,goal=YardStyle.finish(n)
                    local key = "Skin"..id
                    local selected = Kit.read(player,key)
                    local active = selected == 0 and Kit.read(player,"Finish") ~= "Standard" and tier
                        or YardStyle.finish(math.min(n,selected))
                    local label = active and t(active[2],active[3]) or "Standard"
                    if selected == 0 then label = "Auto · "..label end
                    local progress = n..(goal and " / "..goal or "  ★")
                    button(i,name(id).."    "..progress.."\n"..label.."  ›",function()
                        local options = Kit.choices[key]
                        local nextValue = options[(table.find(options,selected) or 0)%#options+1]
                        kit:FireServer(key,nextValue <= n and nextValue or 0)
                    end)
                end
                local copper = Kit.read(player,"Finish") == "Copper"
                local choice = text(panel,20,337,540,40,copper and t("Auto · Best unlocked finish","Auto · Meilleure finition acquise")
                    or t("Auto · Standard","Auto · Standard"),ink,amber,function()
                    kit:FireServer("Finish",copper and "Standard" or "Copper")
                end)
                choice.Name="Finish"
                if keep=="Finish" then first=choice end
            else
                title.Text=t("CONTROLS","COMMANDES")
                cycle(1,t("RETICLE","RÉTICULE"),"Reticle")
                cycle(2,t("ADS SCALE","VISÉE"),"ADS")
                cycle(3,t("FIRE SIDE","CÔTÉ TIR"),"Hand")
                cycle(4,t("SOLO AI","IA SOLO"),"Training")
                if UIS.TouchEnabled then
                    button(5,t("MOVE FIRE / AIM","DÉPLACER TIR / VISÉE"),function()
                        page="editor"
                        panel.Visible=false
                        disposeEditor=editTouch(shade,nativeJump,t,function(value)
                            if value then kit:FireServer("Placement",value) end
                            show("controls")
                        end)
                    end,true)
                end
                cycle(6,t("GUN AUDIO %","SON DES ARMES %"),"Guns")
                cycle(7,t("IMPACTS / GRENADES %","IMPACTS / GRENADES %"),"Effects")
                footer(t("Training range  ›  Hub  ›  Sparring","Stand  ›  Hub  ›  Duel IA"))
            end
            if which~="home" and which~="training" then
                local state=player:GetAttribute("KitStatus") or "…"
                text(panel,350,18,95,34,state,cyan)
                title.Size=UDim2.fromOffset(323,47)
            end
        end
        focus(first)
    end
    local function toggle()
        if inVote() then return end
        if page then close() else show("home") end
    end
    local utility = RS:WaitForChild("IronYardThrow")
    local function toss()
        local camera=workspace.CurrentCamera
        if not camera or page or hud:isSettingsOpen() or GS.MenuIsOpen or gui:GetAttribute("IronYardDuelMenuOpen")
            or Range.active(player) or UIS:GetFocusedTextBox() then return end
        utility:FireServer(camera.CFrame.LookVector,workspace:GetAttribute("IronYardFireEpoch"))
    end
    local throwButton=text(layer,0,0,74,34,"G",pale,slate,toss)
    throwButton.Selectable=false
    local function updateUtility()
        local character=player.Character
        local spent=character and character:GetAttribute("UtilityEpoch")==workspace:GetAttribute("IronYardFireEpoch")
        throwButton.Visible=character~=nil and not page and not hud:isSettingsOpen() and not gui:GetAttribute("IronYardDuelMenuOpen")
            and not Range.active(player) and workspace:GetAttribute("NeonMatchPhase")=="LIVE"
        throwButton.Interactable=not spent
        local smoke=Kit.read(player,"Utility"..Kit.read(player,"Slot"))=="Smoke"
        throwButton.Text=spent and "—" or (UIS.TouchEnabled and "" or "G · ")..(smoke and t("SMOKE","FUMÉE") or "FRAG")

    end
    local utilityConnection
    local function bindLife(character)
        if utilityConnection then utilityConnection:Disconnect() end
        if character then utilityConnection=character:GetAttributeChangedSignal("UtilityEpoch"):Connect(updateUtility) end
        updateUtility()
    end
    player.CharacterAdded:Connect(bindLife)
    bindLife(player.Character)
    workspace:GetAttributeChangedSignal("IronYardFireEpoch"):Connect(updateUtility)
    player:GetAttributeChangedSignal(Range.ATTRIBUTE):Connect(updateUtility)
    local launch=text(layer,10,12,86,34,"☰  HUB",amber,ink,toggle)
    launch.Selectable=false
    local function arrange()
        local compact=layer.AbsoluteSize.X<550
        launch.Size=UDim2.fromOffset(compact and 48 or 86,42)
        launch.Text=compact and "HUB" or "☰  HUB"
        throwButton.Size=UDim2.fromOffset(compact and 48 or 74,42)
        throwButton.Position=UDim2.new(1,compact and -58 or -84,0,UIS.TouchEnabled and 10 or 55)
    end
    layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
    arrange()
    local function refresh()
        updateUtility()
        local voting=inVote()
        launch.Visible=not voting and not page and not hud:isSettingsOpen() and not gui:GetAttribute("IronYardDuelMenuOpen")
            and (Range.active(player) or workspace:GetAttribute("NeonMatchPhase")~="RESULTS")
        if voting then show("vote")
        elseif page=="vote" or (workspace:GetAttribute("NeonMatchPhase")=="RESULTS" and not Range.active(player)) then close() end
    end
    gui:GetAttributeChangedSignal("IronYardHub"):Connect(function() task.defer(refresh) end)
    gui:GetAttributeChangedSignal("IronYardDuelMenuOpen"):Connect(refresh)
    gui:GetAttributeChangedSignal("IronYardOpenTraining"):Connect(openTraining)
    gui:GetAttributeChangedSignal("IronYardSettingsOpen"):Connect(refresh)
    workspace:GetAttributeChangedSignal("IronYardVote"):Connect(refresh)
    workspace:GetAttributeChangedSignal("NeonMatchPhase"):Connect(refresh)
    player:GetAttributeChangedSignal("IronYardMyVote"):Connect(refresh)
    player:GetAttributeChangedSignal(Range.ATTRIBUTE):Connect(close)
    local lastLock = Range.lockedDrillWeapon(player)
    player:GetAttributeChangedSignal(Range.DRILL_ATTRIBUTE):Connect(function()
        local token=pendingTraining
        local drill=Range.drill(player)
        if token and token.start and token.session==Range.session(player) and drill
            and drill.id==token.previous+1 and drill.mode==token.mode then
            pendingTraining=nil
            if page=="training" then close() end
        end
        local locked = Range.lockedDrillWeapon(player)
        if lastLock ~= locked and page == "preview" then show("preview") end
        lastLock = locked
    end)
    local redrawPending=false
    player.AttributeChanged:Connect(function(key)
        if key:sub(1,3)=="Kit" then updateUtility() end
        local stats=(page=="history" and key=="RecordHistory" or page=="weekly" and key:sub(1,6)=="Record")
            or (page=="mastery" or page=="career") and key:sub(1,6)=="Record"
        local appearance=page=="home" and (key=="IronYardProgressLevel" or key=="IronYardFinishPreference"
            or key=="IronYardObjectiveFinishUnlocked" or key=="KitFinish"
            or key=="RecordMaster"..(visuals.currentWeaponId or ""))
        local training=page=="training" and (key==Range.DRILL_ATTRIBUTE or key==Range.DRILL_MODE_ATTRIBUTE
            or key=="IronYardSpar" or key:sub(1,#Range.DRILL_BEST_ATTRIBUTE)==Range.DRILL_BEST_ATTRIBUTE)
        local token=pendingTraining
        if key==Range.DRILL_MODE_ATTRIBUTE and token and not token.start
            and token.session==Range.session(player) and Range.drillMode(player)==token.mode then
            pendingTraining=nil
        end
        local rank=page=="league" and key:sub(1,6)=="League"
        local profile=(page=="base" or page=="shop" or page=="collection" or page=="contracts" or page=="pass" or page=="cases")
            and key:sub(1,8)=="IronYard"
        local wallet=page=="home" and (key=="IronYardScrap" or key:sub(1,15)=="IronYardMission")
        if page and page~="vote" and page~="editor" and (stats or rank or appearance or training or profile or wallet or (key:sub(1,3)=="Kit" and (page~="home" or key=="KitLanguage" or key:sub(1,10)=="KitUtility" or key=="KitSlot")) or key=="IronYardPracticeNotice") then
            if not redrawPending then
                redrawPending=true
                task.defer(function()
                    redrawPending=false
                    if page and page~="vote" and page~="editor" then show(page) end
                end)
            end
        end
    end)
    UIS.InputBegan:Connect(function(input,used)
        if used or GS.MenuIsOpen then return end
        if page=="home" and (input.KeyCode==Enum.KeyCode.B or input.KeyCode==Enum.KeyCode.ButtonX) then
            show("base")
            return
        end
        if input.KeyCode==Enum.KeyCode.ButtonB or input.KeyCode==Enum.KeyCode.Backspace then
            local target=HubNavigation.backTarget(page)
            if target then show(target) return end
        end
        if input.KeyCode==Enum.KeyCode.G or (input.KeyCode==Enum.KeyCode.DPadUp and UIS:IsGamepadButtonDown(input.UserInputType,Enum.KeyCode.ButtonL2)) then toss() end
        if input.KeyCode==Enum.KeyCode.H or input.KeyCode==Enum.KeyCode.ButtonSelect then toggle() end
    end)
    GS.MenuClosed:Connect(refresh)
    refresh()
    if not workspace:GetAttribute("IronYardDedicatedDuel") and not Range.active(player)
        and workspace:GetAttribute("NeonMatchPhase")~="LIVE" then show("home") end
end
