"""Simulate local menu interactions and check the diorama's projection in Luau."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
def client(name):
    return (root/f'src/client/{name}.luau').read_text()

scene=client('OperatorShowcase')
hub=client('OperationsHub')
fixture=r"""
local objects={}
local function signal()
    return {Connect=function(self,f) self.fire=f end}
end
local function new(kind)
    local obj={kind=kind,AbsoluteSize=vector.create(512,320),Activated=signal()}
    table.insert(objects,obj)
    function obj:GetChildren()
        local result={}
        for _,item in ipairs(objects) do
            if item.Parent==self and not item.dead then table.insert(result,item) end
        end
        return result
    end
    function obj:Destroy()
        self.dead=true
        for _,child in ipairs(self:GetChildren()) do child:Destroy() end
    end
    function obj:FindFirstChild(name)
        for _,item in ipairs(self:GetChildren()) do if item.Name==name then return item end end
    end
    function obj:GetAttribute(k) return self[k] end
    function obj:SetAttribute(k,v) self[k]=v end
    obj.GetPropertyChangedSignal=signal
    local signals={}
    function obj:GetAttributeChangedSignal(key)
        if not signals[key] then signals[key]=signal() end
        return signals[key]
    end
    return obj
end
local function find(name)
    for _,obj in ipairs(objects) do
        if obj.Name==name and not obj.dead then return obj end
    end
    error(name)
end
local function pair(x,y) return {x=x,y=y} end
local Instance={new=new}
local Vector3={new=vector.create}
local Vector2={new=pair}
local Color3={fromRGB=vector.create}
local frame={}
frame.__mul=function(a,b) return setmetatable({pos=a.pos,roll=a.roll or b},frame) end
local CFrame={new=function(...) return setmetatable({pos=type((...))=="vector" and (...) or vector.create(...)},frame) end,
    Angles=function(_,_,roll) return roll end,lookAt=function(eye,target) return {eye=eye,target=target} end}
local UDim2={fromOffset=pair,fromScale=pair,new=pair}
local UDim={new=pair}
local Enum=setmetatable({},{__index=function() return {} end})
local player=new("Player")
local Players={GetPlayers=function() return {player} end}
player.PlayerGui=new("PlayerGui")
player.CharacterAdded=signal()
player.AttributeChanged=signal()
player.LocaleId="fr-fr"
player.IronYardProgressLevel=3
local workspace=new("Workspace")
local UIS={device="Touch",LastInputTypeChanged=signal(),InputBegan=signal(),GetLastInputType=function(self) return {Name=self.device} end}
local GS={MenuClosed=signal()}
local timeouts={}
local task={defer=function(fn,...) fn(...) end,delay=function(_,fn) table.insert(timeouts,fn) end}
local lastTraining
local remotes={}
for _,name in ipairs({"SelectPracticeDrill","StartPracticeDrill","LoadPracticeRecords"}) do
    remotes[name]={FireServer=function(_,...) lastTraining={name,...} end}
end
local Maps=require("../src/shared/DuelSpawnPlan")
local lastChoice
local profileCall
local RS={FindFirstChild=function() return nil end,WaitForChild=function()
    return {FireServer=function(_,key,...)
        if key=="open" or key=="claim" or key=="buy" or key=="equip" then profileCall={key,...}
        else lastChoice={key,...} end
    end}
end}
local Kit=require("../src/shared/OperatorKit")
local Range=require("../src/shared/PracticeMode")
local MatchLanguage=require("../src/shared/MatchLanguage")
local Objectives=require("../src/shared/SessionObjectives")
local Finishes=require("../src/shared/OperatorFinishes")
local YardStyle=require("../src/shared/YardStyle")
local HubNavigation=require("../src/shared/HubNavigation")
local Weapons=require("../src/shared/WeaponConfig")
local Shop=require("../src/shared/Shop")
local Cosmetics=require("../src/shared/Cosmetics")
local Cases=require("../src/shared/Cases")
local Contracts=require("../src/shared/Contracts")
local SeasonPass=require("../src/shared/SeasonPass")
local shown, equipped, inspected, angle, zoom
local function preview(panel,visuals,id)
    shown=id
    local view=new("ViewportFrame")
    view.Name="Turntable"
    view.Parent=panel
    return function(delta,scale) angle=delta zoom=scale end
end
local showcase=(function()
"""
fixture+=scene[scene.index('local function rgb'):]+'\nend)()\nlocal mount=(function()\n'
fixture+=hub[hub.index('local gui ='):].replace('local remotes = require(RS.Shared.PrecisionNet).getRemotes(false)','')
fixture+=r"""
end)()
local function checkProjection()
    local view=find("OperatorBay")
    local cf=view.CurrentCamera.CFrame
    local dir=vector.normalize(cf.target-cf.eye)
    local right=vector.normalize(vector.cross(dir,vector.create(0,1,0)))
    local up=vector.cross(right,dir)
    -- Project the largest allowed slung weapon envelope, including its
    -- front face, at every camera stop.
    local roll=math.rad(-24)
    for x=-1,1,2 do
        for y=-1,1,2 do
            for z=-1,1,2 do
                local point=vector.create(1.675*x*math.cos(roll)-0.59*y*math.sin(roll),
                    2.85+1.675*x*math.sin(roll)+0.59*y*math.cos(roll),-1.14+0.30*z)
                local d=point-cf.eye
                local height=vector.dot(d,dir)*math.tan(math.rad(view.CurrentCamera.FieldOfView/2))
                assert(math.abs(vector.dot(d,up))<height)
                assert(math.abs(vector.dot(d,right))<height*view.Size.x/view.Size.y)
            end
        end
    end
    local parts=find("Operator"):GetChildren()
    assert(#parts>=30 and #parts<=50)
    for _,p in ipairs(parts) do
        assert(p.Anchored and not p.CanQuery and not p.CanCollide)
        local d=p.CFrame.pos-cf.eye
        local c,s=math.cos(p.CFrame.roll),math.sin(p.CFrame.roll)
        for _,axis in ipairs({up,right}) do
            local scale=math.tan(math.rad(view.CurrentCamera.FieldOfView/2))*(axis==up and 1 or view.Size.x/view.Size.y)
            for _,sign in ipairs({-1,1}) do
                local normal=sign*axis-dir*scale
                local localNormal=vector.create(c*normal.X+s*normal.Y,-s*normal.X+c*normal.Y,normal.Z)
                assert(vector.dot(d,normal)+0.5*vector.dot(vector.abs(localNormal),p.Size)<0,p.Name)
            end
        end
    end
end
local leftTraining=false
mount({isSettingsOpen=function() return false end},function(id) equipped=id end,function() leftTraining=true end,
    {currentWeaponId="AssaultRifle",inspect=function() inspected=true end,previewModel=function(_,id)
        local gun=new("Model")
        gun.Name=id
        function gun:GetBoundingBox() return {Position=vector.zero},vector.create(0.5,1.2,5) end
        function gun:ScaleTo(scale) self.scale=scale end
        function gun:PivotTo(cf) self.placement=cf end
        return gun
    end})
local view=find("OperatorBay")
for i=1,8 do
    local b=find("Option"..i)
    assert(b.Position.x>view.Position.x+view.Size.x and b.Position.x+b.Size.x<=560)
    assert(b.Position.y+b.Size.y<=330)
    checkProjection()
    find("TurnRight").Activated.fire()
end
assert(player.PlayerGui.IronYardPreviewScene=="HOME/AssaultRifle/0/1x")
local gun=find("AssaultRifle")
assert(gun.Parent==view and math.abs(gun.scale-0.67)<1e-5)
assert(gun.placement.pos.Z < -0.84 and find("NextFinish").Text:find("Cuivre"))
assert(find("Option1").Text=="JOUER EN FFA")
assert(find("Pauldron").Color==vector.create(184,158,116))
find("Option1").Activated.fire()
assert(player.PlayerGui.IronYardPreviewScene==nil)
assert(view.dead and gun.dead and not player.PlayerGui.IronYardHub)
UIS.InputBegan.fire({KeyCode="H"},false)
"""
fixture=fixture.replace('local Enum=setmetatable({},','local Enum=setmetatable({KeyCode={H="H",B="B",Backspace="Backspace",ButtonB="ButtonB",ButtonX="ButtonX"}},')
fixture+='''
local function label(value)
    for _,obj in ipairs(objects) do
        if not obj.dead and obj.Text==value then return obj end
    end
    error(value)
end
label("NOUVEAU : joue une manche, gagne du SCRAP, dépense-le dans BASE")
find("HubBase").Activated.fire()
label("BASE YARD   /   0 SCRAP")
assert(find("Option6").Text=="PROCHAIN MODE  ·  GUN GAME (SOLO VS IA)", "bouton Gun Game solo: "..tostring(find("Option6").Text))
find("Option8").Activated.fire()
label("CAISSES   /   0 SCRAP")
find("Case_SalvageCrate").Activated.fire()
assert(profileCall and profileCall[1]=="open" and profileCall[2]=="SalvageCrate")
find("HubBack").Activated.fire()
find("Option1").Activated.fire()
label("CONTRATS   /   0 SCRAP")
find("HubBack").Activated.fire()
find("Option3").Activated.fire()
label("BOUTIQUE DU JOUR   /   0 SCRAP")
find("HubBack").Activated.fire()
find("Option4").Activated.fire()
label("COLLECTION   /   WRAP")
find("HubBack").Activated.fire()
find("Option7").Activated.fire()
label("TOP 10 CLASSÉ")
find("HubBack").Activated.fire()
find("HubBack").Activated.fire()
UIS.InputBegan.fire({KeyCode="ButtonX"},false)
label("BASE YARD   /   0 SCRAP")
UIS.InputBegan.fire({KeyCode="ButtonB"},false)
label("NOUVEAU : joue une manche, gagne du SCRAP, dépense-le dans BASE")
UIS.InputBegan.fire({KeyCode="Backspace"},false)
UIS.InputBegan.fire({KeyCode="B"},false)
label("BASE YARD   /   0 SCRAP")
find("HubBack").Activated.fire()
for _,pair in ipairs({{24,"24 / 25"},{25,"Acier noir"},{100,"Or"},{250,"Prestige"},{500,"★ MAX"}}) do
    player.RecordMasterAssaultRifle=pair[1]
    player.AttributeChanged.fire("RecordMasterAssaultRifle")
    assert(find("NextFinish").Text:find(pair[2],1,true))
end
find("NextFinish").Activated.fire()
label("MAÎTRISE DES ARMES")
find("Option1").Activated.fire()
assert(lastChoice[1]=="SkinAssaultRifle" and lastChoice[2]==-1)
player.KitSkinAssaultRifle=-1
player.AttributeChanged.fire("KitSkinAssaultRifle")
find("Option1").Activated.fire()
assert(lastChoice[2]==25)
label("RETOUR").Activated.fire()
find("Option4").Activated.fire()
find("ArsenalFinishes").Activated.fire()
label("MAÎTRISE DES ARMES")
label("RETOUR").Activated.fire()
assert(find("ArsenalFinishes").Text=="FINITIONS")
label("En combat, touche FUMÉE ou FRAG")
UIS.device="Gamepad1"
UIS.LastInputTypeChanged.fire()
label("LT + ↑  ·  Lancer la grenade")
UIS.device="Touch"
UIS.LastInputTypeChanged.fire()
find("Option7").Activated.fire()
for _,id in ipairs(Weapons.All) do
    assert(player.PlayerGui.IronYardPreviewScene=="ARSENAL/"..id.."/0/1x")
    assert(shown==id and not equipped and not inspected)
    local previous=find("Turntable")
    find("Next").Activated.fire()
    assert(previous.dead)
end
assert(shown=="AssaultRifle" and find("Equip").Text=="INSPECTER")
find("Previous").Activated.fire()
assert(shown==Weapons.All[#Weapons.All] and find("Equip").Text=="ÉQUIPER")
find("Zoom").Activated.fire()
assert(zoom==1.5)
find("Right").Activated.fire()
assert(angle==math.pi/6)
assert(player.PlayerGui.IronYardPreviewScene=="ARSENAL/"..shown.."/30/1.5x")
find("Equip").Activated.fire()
assert(equipped==shown and not inspected and not player.PlayerGui.IronYardHub)
UIS.InputBegan.fire({KeyCode="H"},false)
find("Option4").Activated.fire()
find("Option8").Activated.fire()
label("DÉGÂTS MAX.")
label("102")
for _=1,4 do find("Distance").Activated.fire() end
label("—")
label("RETOUR").Activated.fire()
assert(find("Option8").Text=="COMPARER")
label("RETOUR").Activated.fire()
find("Option5").Activated.fire()
find("Weekly").Activated.fire()
label("☆ SHARPSHOOTER")
label("RETOUR").Activated.fire()
find("Option8").Activated.fire()
label("Aucun match enregistré")
player.RecordHistory="2v2,DOCK,0,2,W,FORFEIT|FFA,YARD,5,3,D,FFA,5,10"
player.AttributeChanged.fire("RecordHistory")
label("VICTOIRE")
label("0 – 2  FORFAIT")
label("ÉGALITÉ")
label("FFA   /   IRON YARD\\n50%  ·  5/10 touches")
label("RETOUR").Activated.fire()
assert(find("Option8").Text=="HISTORIQUE")
label("RETOUR").Activated.fire()
local nextView=find("OperatorBay")
find("Option2").Activated.fire()
assert(nextView.dead and player.PlayerGui.IronYardOpenDuels)
player[Range.ATTRIBUTE]=1
workspace.NeonMatchPhase="RESULTS"
player.PlayerGui:GetAttributeChangedSignal("IronYardOpenTraining").fire()
assert(lastTraining[1]=="LoadPracticeRecords" and lastTraining[2]==1)
for _,id in ipairs(Range.DRILL_MODES) do
    assert(find("Drill"..id).Size.x==176)
end
local best=Range.drillBestAttributes("Shotgun")
player[best]="6:4:3"
player.AttributeChanged.fire(best)
assert(find("DrillShotgun").Text:find("3 cibles · 67 %",1,true))
find("DrillShotgun").Activated.fire()
assert(lastTraining[1]=="SelectPracticeDrill" and lastTraining[3]=="Shotgun")
assert(not find("StartTraining").Activated.fire)
timeouts[#timeouts]()
label("Demande non confirmée · Réessaie")
find("DrillShotgun").Activated.fire()
player[Range.DRILL_MODE_ATTRIBUTE]="Shotgun"
player.AttributeChanged.fire(Range.DRILL_MODE_ATTRIBUTE)
find("StartTraining").Activated.fire()
assert(lastTraining[1]=="StartPracticeDrill" and lastTraining[2]==1 and lastTraining[3]==0 and lastTraining[4]=="Shotgun")
assert(player.PlayerGui.IronYardHub)
player[Range.DRILL_ATTRIBUTE]="1:1:3000:33000:0:0:0:0:Shotgun"
player:GetAttributeChangedSignal(Range.DRILL_ATTRIBUTE).fire()
assert(not player.PlayerGui.IronYardHub)
UIS.InputBegan.fire({KeyCode="H"},false)
find("Option3").Activated.fire()
assert(find("StartTraining").Text=="REPRENDRE" and not find("DrillKnife").Activated.fire)
find("LeaveTraining").Activated.fire()
assert(leftTraining)
print("Hub: preview, duel access and training menu acknowledgement, timeout and active drill passed.")
'''
with tempfile.TemporaryDirectory(dir=root) as work:
    path=Path(work)/'hub.luau'
    path.write_text(fixture)
    subprocess.run([str(Path(sys.argv[1]).resolve()),str(path)],check=True)
