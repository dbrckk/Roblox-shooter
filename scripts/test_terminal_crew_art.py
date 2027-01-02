"""Cross-check authored crew GLBs against runtime role, origin, and bounds contracts."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / "tools/blender"))
from prepare_terminal_enemy_import import AXES, ORIGIN, parse, prepare
from validate_terminal_infected import ANCHORS, validate

assets = root / "assets/blender/terminal-zero"
cases = []
for kind, filename, anchors in [
    ("VIEW", "TZ-view-arms-v1.glb", {"LEFT": [-.44, 0, 0], "RIGHT": [.44, 0, 0]}),
    ("OPERATOR", "TZ-operator-v1.glb", ANCHORS),
]:
    original = (assets / filename).read_bytes()
    baked, _ = parse(prepare(original, kind, set(anchors)))
    markers = {n["name"][7:]: tuple(n["translation"]) for n in baked["nodes"] if n["name"].startswith("TZ_CAL_")}
    assert markers == AXES
    report = validate(assets / filename, kind, anchors, max_triangles=3200 if kind == "OPERATOR" else 1000)
    for name, anchor in anchors.items():
        low, high = report["local_bounds"][name]
        size = [hi - lo for lo, hi in zip(low, high)]
        center = [a + (lo + hi) / 2 for a, lo, hi in zip(anchor, low, high)]
        cases.append((kind, name, size, center, anchor))
        # Calibrated math must work whether the importer centers mesh parts
        # on their bounds or preserves the authored node pivot.
        cases.append((kind, name, size, anchor, anchor))

program = """
local Crew=require("../src/shared/SurvivalCrewArtPlan")
local Rig=require("../src/shared/SurvivalEnemyArtPlan")
local Roles=require("../src/shared/WeaponPartMotionRole")
assert(Roles.classify("Pistol","LeftTerminalGlove")==Roles.LEFT_HAND)
assert(Roles.classify("Sniper","RightTerminalGlove")==Roles.SNIPER_RIGHT_HAND)
assert(Roles.classify("AssaultRifle","RightTerminalGlove")==Roles.STATIC)
assert(Crew.validLimb("Torso",2,2,1,1))
assert(Crew.validLimb("Right Arm",1.1,2.2,1.1,1.1))
assert(not Crew.validLimb("Right Arm",1,.94,1,1))
assert(not Crew.validLimb("Head",1,1,1,0))
assert(not Crew.validHand(.58,.65,1.04,10,0,0))
assert(not Crew.validHand(.58,.65,1.55,0,0,0))
"""
program += f"assert(Crew.CALIBRATION_ORIGIN_X=={ORIGIN[0]})\n"
for kind, name, size, center, anchor in cases:
    program += f'''
do
    local sourceX, sourceY, sourceZ = {",".join(map(str,center))}
    local sizeX,sizeY,sizeZ = {",".join(map(str,size))}
    -- Simulate arbitrary import translation and scale; translation cancels.
    for _, scale in ipairs({{.02,1,3.8}}) do
        local markerX=(Crew.CALIBRATION_ORIGIN_X*scale+47)
        local recoveredOrigin=markerX-Crew.CALIBRATION_ORIGIN_X*scale
        local x=-((sourceX*scale+47)-recoveredOrigin)/scale
        local y=((sourceY*scale-13)-(-13))/scale
        local z=-((sourceZ*scale+61)-61)/scale
'''
    if kind == "VIEW":
        program += f'''
        local hand
        for _,h in ipairs(Crew.HANDS) do if h.role=={json.dumps(name)} then hand=h end end
        assert(hand and hand.x=={-anchor[0]})
        assert(hand.side=={json.dumps("Right" if name == "LEFT" else "Left")})
        assert(Crew.validHand(sizeX,sizeY,sizeZ,x-hand.x,y,z))
        assert(sizeX*Crew.VIEW_SCALE<.40 and sizeY*Crew.VIEW_SCALE<.46)
'''
    else:
        program += f'''
        local row
        for _,r in ipairs(Rig.PARTS) do if r[1]=={json.dumps(name)} then row=r end end
        assert(row and row[3]=={anchor[0]} and row[4]=={anchor[1]})
        assert(Rig.validPiece(sizeX,sizeY,sizeZ,x+row[3],y-row[4],z))
'''
    program += "    end\nend\n"
program += 'print("PASS: calibrated R6 limb and FPS wrist geometry, sides, and animation roles")\n'
runtime = (root / "src/server/SurvivalCrewArt.luau").read_text()
body = runtime[runtime.index("local Art={}"):runtime.rindex("return Art")]
program += r'''
do
local Plan=require("../src/shared/SurvivalCrewArtPlan")
local Rig=require("../src/shared/SurvivalEnemyArtPlan")
local function instance(kind)
    local obj={ClassName=kind, children={}, attrs={}}
    function obj:IsA(wanted) return self.ClassName==wanted or (self.ClassName=="MeshPart" and wanted=="BasePart") end
    function obj:FindFirstChild(name) return self.children[name] end
    function obj:FindFirstChildOfClass(class) return self.children[class] end
    function obj:GetChildren() local all={} for _,x in pairs(self.children) do table.insert(all,x) end return all end
    obj.GetDescendants=obj.GetChildren
    function obj:GetAttribute(k) return self.attrs[k] end
    function obj:SetAttribute(k,v) self.attrs[k]=v end
    function obj:Destroy() self.destroyed=true end
    return obj
end
local world={}
local function v(x,y,z)
    return setmetatable({X=x,Y=y,Z=z},{__mul=function(a,n) return v(a.X*n,a.Y*n,a.Z*n) end})
end
local function cf(x,y,z)
    local pos=type(x)=="table" and x or v(x or 0,y or 0,z or 0)
    local obj={X=pos.X,Y=pos.Y,Z=pos.Z,Position=pos}
    obj.Rotation=obj
    return setmetatable(obj,{__mul=function(a,b) return cf(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end})
end
local ServerStorage,ReplicatedStorage=instance("Folder"),instance("Folder")
local CFrame={new=cf}
local Enum={HumanoidRigType={R6="R6",R15="R15"}}
local created={}
local Instance={new=function(kind)
    local obj=instance(kind)
    table.insert(created,obj)
    return obj
end}
local function part(w,h,d,x,y,z)
    local obj=instance("MeshPart")
    obj.Size,obj.CFrame,obj.MeshId,obj.Archivable=v(w,h,d),cf(x,y,z),"mesh",true
    obj.Transparency=0
    function obj:Clone()
        if self.fails then return nil end
        return part(w,h,d,x,y,z)
    end
    return obj
end
''' + body + r'''
local function actor(rig)
    local ch=instance("Model")
    ch.Parent=world
    function ch:GetScale() return 1 end
    ch.children.Humanoid={Health=100,RigType=rig}
    for _,row in ipairs(Rig.PARTS) do
        ch.children[row[2]]=part(row[2]=="Torso" and 2 or 1,row[2]=="Head" and 1 or 2,1)
        ch.children[row[2]].Name=row[2]
    end
    return ch
end
local function unchanged(ch)
    for _,row in ipairs(Rig.PARTS) do assert(ch.children[row[2]].Transparency==0) end
end
local ch=actor("R6")
assert(not Art.mount(ch)); unchanged(ch)
local registry=instance("Folder"); ServerStorage.children.TZ_VisualArt=registry
local entry=instance("Folder"); registry.children.OPERATOR=entry
entry:SetAttribute("TZArtVersion",1)
for _,row in ipairs(Rig.PARTS) do entry.children[row[1]]=part(1,1,1,-row[3],row[4],0) end
entry.children.RIGHT_LEG.fails=true
assert(not Art.mount(ch)); unchanged(ch)
assert(ch:GetAttribute("TZOperatorVisual")==nil)
entry.children.RIGHT_LEG.fails=false
local r15=actor("R15"); assert(not Art.mount(r15)); unchanged(r15)
assert(Art.mount(ch) and ch:GetAttribute("TZOperatorVisual")=="MOUNTED")
for _,row in ipairs(Rig.PARTS) do assert(ch.children[row[2]].Transparency==1) end
for _,w in ipairs(created) do
    if w.ClassName=="WeldConstraint" then
        local p=w.Part1
        assert(not p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide and p.Massless)
        assert(p.CFrame.X==w.Part0.CFrame.X and p.CFrame.Y==w.Part0.CFrame.Y)
    end
end
end
print("PASS: missing/incomplete or incompatible survivor falls back; successful mount is passive")
'''
with tempfile.TemporaryDirectory(dir=root) as tmp:
    test = Path(tmp) / "crew.luau"
    test.write_text(program, encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(test)], check=True)
