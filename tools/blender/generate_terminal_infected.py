"""Generate three original low-poly infected, six R6-aligned mesh pieces each.

blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_infected.py -- --out /tmp/terminal-infected
"""
import argparse
import hashlib
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

p=argparse.ArgumentParser()
p.add_argument("--out",type=Path,required=True)
p.add_argument("--no-render",action="store_true")
opt=p.parse_args(sys.argv[sys.argv.index("--")+1:])
opt.out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.context.preferences.filepaths.save_version=0
bpy.context.scene.unit_settings.system="NONE"

PAL={
    "skin":(.29,.34,.23),"shadow":(.16,.21,.15),"ash":(.53,.56,.39),"eye":(.86,.85,.66),
    "black":(.067,.080,.070),"wrap":(.54,.51,.39),"steel":(.32,.33,.31),"sole":(.09,.10,.10),
    "work":(.24,.35,.32),"worklight":(.38,.47,.40),"moss":(.25,.29,.20),"traffic":(.84,.59,.22),
    "runner":(.43,.20,.14),"runnerlight":(.59,.29,.20),"ochre":(.75,.39,.18),"sheen":(.61,.58,.47),
    "bruise":(.29,.25,.35),"pad":(.40,.34,.44),"purple":(.52,.46,.54),"char":(.16,.15,.20),
    "collar":(.25,.22,.21),"mud":(.22,.19,.15),"tan":(.61,.46,.35),"repair":(.65,.61,.43),
}
N=8
S=128
T=S//N
slots={name:((i%N+.5)/N,(i//N+.5)/N) for i,name in enumerate(PAL)}
atlas=bpy.data.images.new("TZ infected pigment atlas",width=S,height=S,alpha=False)
pix=[.08,.08,.08,1.0]*(S*S)
for index, (_,rgb) in enumerate(PAL.items()):
    x,y=(index%N)*T,(index//N)*T
    for iy in range(y,y+T):
        for ix in range(x,x+T):
            off=(iy*S+ix)*4
            pix[off:off+4]=[*rgb,1]
atlas.pixels.foreach_set(pix)
atlas.file_format="PNG"
atlas.pack()
ink=bpy.data.materials.new("TZ / infected workwear atlas")
ink.use_nodes=True
nodes,links=ink.node_tree.nodes,ink.node_tree.links
bs=nodes.get("Principled BSDF")
bs.inputs["Roughness"].default_value=.84
tex=nodes.new("ShaderNodeTexImage")
tex.image=atlas
tex.interpolation="Closest"
links.new(tex.outputs["Color"],bs.inputs["Base Color"])

PIVOTS={
    "TORSO":(0,0,3),"HEAD":(0,0,4.5),
    "LEFT_ARM":(-1.5,0,3),"RIGHT_ARM":(1.5,0,3),
    "LEFT_LEG":(-.5,0,1),"RIGHT_LEG":(.5,0,1),
}
CAST=[
    dict(id="WALKER",label="MARCHEUR",uniform="work",accent="traffic",relief="worklight",width=.90,depth=.46,
         lean=.055,shoulder=.37,boot=.72,skin="skin",cap="moss",arm=.94,pose=0),
    dict(id="SPRINTER",label="SPRINTEUR",uniform="runner",accent="ochre",relief="runnerlight",width=.73,depth=.37,
         lean=.24,shoulder=.31,boot=.63,skin="ash",cap="tan",arm=.83,pose=1),
    dict(id="BRUISER",label="COGNEUR",uniform="bruise",accent="purple",relief="pad",width=1.13,depth=.60,
         lean=.025,shoulder=.56,boot=.94,skin="shadow",cap="char",arm=1.19,pose=2),
]


def tint(group,obj,color):
    obj.data.materials.append(ink)
    uv=obj.data.uv_layers.new(name="TZ palette")
    # Keep the manufacturer's UV map first only if it is the palette map.
    for layer in list(obj.data.uv_layers):
        if layer.name!=uv.name:
            obj.data.uv_layers.remove(layer)
    uv=obj.data.uv_layers[0]
    uv.active_render=True
    obj.data.uv_layers.active=uv
    u,v=slots[color]
    # Pad the swatch sampling coordinates and retain nonzero UV triangle area.
    for face in obj.data.polygons:
        loops=list(face.loop_indices)
        for i,k in enumerate(loops):
            a=2*math.pi*i/len(loops)
            uv.data[k].uv=(u+.027*math.cos(a),v+.027*math.sin(a))
    group.append(obj)


def loft(group,name,rings,color,sides=8,power=.82):
    verts,faces=[],[]
    for z,x,y,rx,ry in rings:
        for i in range(sides):
            a=(i+.5)*2*math.pi/sides
            c,s=math.cos(a),math.sin(a)
            verts.append((x+rx*math.copysign(abs(c)**power,c),y+ry*math.copysign(abs(s)**power,s),z))
    faces.append(tuple(reversed(range(sides))))
    for row in range(len(rings)-1):
        for i in range(sides):
            j=(i+1)%sides
            faces.append((row*sides+i,row*sides+j,(row+1)*sides+j,(row+1)*sides+i))
    faces.append(tuple(range((len(rings)-1)*sides,len(rings)*sides)))
    me=bpy.data.meshes.new(name)
    me.from_pydata(verts,[],faces)
    me.update()
    ob=bpy.data.objects.new(name,me)
    bpy.context.collection.objects.link(ob)
    tint(group,ob,color)


def patch(group,name,xyz,size,color,bevel=.035,angles=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz)
    ob=bpy.context.object
    ob.name=name
    ob.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    b=ob.modifiers.new("Edge break","BEVEL")
    b.width,b.segments=bevel,1
    bpy.ops.object.modifier_apply(modifier=b.name)
    ob.rotation_euler=angles
    tint(group,ob,color)


def build(spec):
    g={key:[] for key in PIVOTS}
    u,a,r,skin=spec["uniform"],spec["accent"],spec["relief"],spec["skin"]
    w,d,sh,ln,k=spec["width"],spec["depth"],spec["shoulder"],spec["lean"],spec["pose"]
    body,head=g["TORSO"],g["HEAD"]
    loft(body,"Dock jacket",[
        (1.97,0,.07,w*.77,d*.76),(2.28,0,.06,w*.83,d*.93),
        (2.99,0,-ln*.39,w*.92,d),(3.50,.028,-ln,w,d*.99),
        (3.83,.012,-ln*.92,w*.88,d*.79),(3.97,0,-ln,.49,d*.65)],u)
    loft(body,"Open collar",[(3.72,0,-ln,.49,d*.83),(4.03,0,-ln,.48,d*.89),
        (4.11,.03,-ln-.045,.36,d*.79)],"collar")
    patch(body,"Off-center chest flap",(-.34,-d-ln*.53,3.04),(.58,.12,.87),r,.065,(0,-.17,.02))
    patch(body,"Diagonal jacket seam",(.23,-d-ln*.56,3.14),(.085,.075,1.18),"black",.02,(0,.24,0))
    patch(body,"Waist webbing",(0,-.045,2.25),(w*1.72,d*1.95,.17),"mud",.04)
    patch(body,"Dangling number card",(-w*.54,-d-ln*.67,3.49),(.33,.077,.31),a,.04,(0,-.18,.05))
    if k==0:
        patch(body,"Damp work vest tail",(.43,-.41,2.45),(.66,.09,.66),r,.05,(0,.20,0))
        patch(body,"Reflective chest strip",(.49,-.50,3.57),(.54,.065,.09),"repair",.018,(0,-.07,0))
    elif k==1:
        patch(body,"Diagonal courier sling",(-.29,-d-ln*.62,3.35),(.13,.09,1.12),"sheen",.026,(0,-.48,0))
        patch(body,"Sling pouch",(.38,.29,3.36),(.57,.34,.69),"mud",.09,(0,.17,0))
    else:
        for s in (-1,1):
            patch(body,"Padded lapel",(s*.62,-d,3.39),(.55,.28,.7),r,.12,(0,s*.17,0))
        patch(body,"Heavy back yoke",(0,.56,3.52),(1.57,.29,.57),"char",.10)

    hx=(-.075,.026,.015)[k]
    hy=-ln*1.35
    h=(.61,.53,.74)[k]
    loft(head,"Weathered facial planes",[
        (4.04,hx+.086,hy-.036,h*.61,.27),(4.17,hx+.025,hy-.09,h*.82,.36),
        (4.43,hx,hy-.032,h,.41),(4.65,hx-.018,hy+.014,h*.97,.44),
        (4.86,hx-.031,hy+.023,h*.75,.34),(4.97,hx-.05,hy+.035,h*.45,.26)],skin,8,.95)
    patch(head,"Lower jaw", (hx+.035,hy-.404,4.205),(h*1.05,.17,.23),"shadow",.06,(0,.11,0))
    patch(head,"Deep brow recess",(hx,hy-.427,4.50),(h*1.57,.056,.17),"black",.045,(0,-.07,0))
    for s in (-1,1):
        patch(head,"Pale eye",(hx+s*h*.39,hy-.461,4.492+s*.021),(.15 if k!=2 else .21,.031,.064),"eye",.015,(0,s*.10,0))
    patch(head,"Bent nose",(hx+.047,hy-.465,4.405),(.16,.169,.19),skin,.04)
    patch(head,"Mouth recess",(hx+.031,hy-.508,4.265),(h*.93,.039,.096),"black",.018,(0,-.11,0))
    patch(head,"Broken tooth line",(hx+.000,hy-.531,4.277),(h*.49,.025,.042),"wrap",.012,(0,-.10,0))
    if k==0:
        loft(head,"Crumpled worker beanie",[(4.71,hx-.035,hy+.058,.61,.41),
            (4.83,hx-.065,hy+.056,.61,.42),(5.02,hx-.133,hy+.074,.45,.34),
            (5.075,hx-.151,hy+.10,.26,.23)],spec["cap"])
    elif k==1:
        patch(head,"Frayed forehead binding",(hx,hy-.40,4.716),(.91,.18,.17),"wrap",.041,(0,.25,0))
        patch(head,"Fabric ear flap",(hx-.40,hy-.05,4.50),(.24,.46,.45),"wrap",.054,(0,.16,0))
        patch(head,"Pointed torn fabric end",(hx-.47,hy+.16,4.34),(.23,.20,.37),"repair",.06,(0,-.57,0))
    else:
        loft(head,"Split work helmet",[(4.52,hx+.12,hy+.103,.73,.407),
            (4.74,hx+.10,hy+.070,.79,.475),(4.96,hx+.03,hy+.095,.63,.40),
            (5.085,hx-.07,hy+.113,.39,.26)],spec["cap"],8,.72)
        patch(head,"Damaged flared brim",(hx+.20,hy-.331,4.704),(.97,.29,.18),r,.06,(.02,.16,0))

    for s,side in ((-1,"LEFT"),(1,"RIGHT")):
        arm,leg=g[side+"_ARM"],g[side+"_LEG"]
        xp=s*(1.46 if k!=2 else 1.65)
        pull=ln*(.48 if s<0 else .9)
        shoulder_x=(.75,.61,.88)[k]
        top_x=(.67,.53,.80)[k]
        loft(arm,"Tapered sleeve",[(2.23,xp,-pull-.14,sh*.60,.25),
            (2.59,xp,-pull-.12,sh*.68,.29),(2.88,xp,-pull*.67,sh*.82,.33),
            (3.31,xp*(shoulder_x+.11),-ln*.58,sh,.37),
            (3.64,xp*shoulder_x,-ln,sh,.34),(3.81,xp*top_x,-ln,sh*.72,.29)],u)
        loft(arm,"Exposed hand",[(1.94+(0.10 if k==1 else 0),xp+s*.045,-pull-.16,sh*.60,.22),
            (2.12,xp+s*.065,-pull-.23,sh*.83,.27),(2.36,xp,-pull-.15,sh*.71,.26)],skin,8)
        patch(arm,"Thumb chevron",(xp-s*sh*.57,-pull-.34,2.18),(.17,.18,.265),skin,.038,(0,s*.27,0))
        if k==2:
            patch(arm,"Broad shoulder pad",(xp*.93,-ln*.33,3.52),(1.14,.86,.54),r,.13,(0,s*.21,0))
            patch(arm,"Forearm wrap",(xp,-.10,2.55),(.78,.76,.50),"char",.09)
        elif k==1:
            patch(arm,"Elbow wraps",(xp,-pull-.18,2.69),(.49,.51,.34),"wrap",.056,(.18,0,0))
        elif s<0:
            patch(arm,"Reflective upper binding",(xp,-.1,3.21),(.73,.65,.14),a,.035,(0,-.13,0))
        x=s*.48
        bw=spec["boot"]
        loft(leg,"Creased trousers",[(.30,x,.058,bw*.36,.29),(.65,x-s*.043,.055,bw*.39,.32),
            (1.09,x+s*.015,.005,bw*.438,.35),(1.65,x,.048,bw*.51,.39),
            (2.15,x,.034,bw*.45,.39)],"char" if k==2 else u)
        patch(leg,"Boot and worn toe",(x,-.095,.239),(bw,.85 if k==1 else .96,.478),"sole",.09)
        patch(leg,"Toe rim",(x,-.396,.179),(bw*.87,.35,.18),"mud",.045)
        patch(leg,"Kneepad",(x,-.338,1.03),(bw*.63,.16,.37),r if k==2 else "mud",.07,(0,s*.13,0))
        if k==1 and s>0:
            patch(leg,"Bent shin stripe",(x,-.317,.72),(.18,.05,.43),a,.033,(0,-.19,0))
    meshes=[]
    for part,anchor in PIVOTS.items():
        bpy.ops.object.select_all(action="DESELECT")
        for ob in g[part]:
            ob.select_set(True)
        bpy.context.view_layer.objects.active=g[part][0]
        bpy.ops.object.join()
        ob=bpy.context.object
        ob.name="TZ_"+spec["id"]+"_"+part
        ob.data.name=ob.name+"_MESH"
        bpy.context.scene.cursor.location=anchor
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        ob.data.calc_loop_triangles()
        meshes.append(ob)
    return meshes


all_models=[]
manifest={}
for spec in CAST:
    actor=build(spec)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in actor:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=actor[0]
    path=opt.out/f'TZ-{spec["id"].lower()}-v1.glb'
    tris=sum(len(o.data.loop_triangles) for o in actor)
    assert tris<=2000, (spec["id"],tris)
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,
                              export_animations=False)
    manifest[spec["id"]]={"file":path.name,"triangles":tris,"sha256":hashlib.sha256(path.read_bytes()).hexdigest()}
    all_models.append(actor)
for i,actor in enumerate(all_models):
    collection=bpy.data.collections.new(CAST[i]["label"])
    bpy.context.scene.collection.children.link(collection)
    for obj in actor:
        for old in list(obj.users_collection):
            old.objects.unlink(obj)
        collection.objects.link(obj)
        obj.location.x+=(i-1)*3.95
bpy.ops.wm.save_as_mainfile(filepath=str(opt.out/"TZ-Infectes-v1.blend"))
(opt.out/"TZ-Infectes-v1.json").write_text(json.dumps({
    "format":"Six independently pivoted meshes, single 128px pigmented atlas",
    "license":"Original project models and generated palette; no third-party inputs.",
    "source":"tools/blender/generate_terminal_infected.py",
    "status":"Offline only; no Roblox IDs or verified import.",
    "pivots_blender":PIVOTS,"profiles":manifest,
},indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if not opt.no_render:
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=32
    scene.cycles.use_denoising=False
    scene.world.color=(.17,.17,.17)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1260,690,100
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.025))
    floor=bpy.data.materials.new("Slate stage")
    floor.diffuse_color=(.019,.032,.039,1)
    bpy.context.object.data.materials.append(floor)

    def aim(obj, point):
        obj.rotation_euler=(Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()

    def light(name,pos,target,color,power,size):
        data=bpy.data.lights.new(name,"AREA")
        data.color,data.energy,data.shape,data.size=color,power,"DISK",size
        ob=bpy.data.objects.new(name,data)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,target)

    light("Overcast bay",(-5,-7,8),(0,0,2.6),(.82,.93,1),1700,8)
    light("Warehouse amber",(7,-5,6),(0,0,2.6),(1,.78,.50),1300,7)
    light("Clothing edge",(1,4,7),(0,0,2.6),(.74,.87,1),1450,8)
    camera_data=bpy.data.cameras.new("Trio identity and scale")
    camera=bpy.data.objects.new(camera_data.name,camera_data)
    scene.collection.objects.link(camera)
    camera.location=(2.7,-18,6.6)
    camera_data.type,camera_data.ortho_scale="ORTHO",13.65
    aim(camera,(0,0,2.53))
    scene.camera=camera
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=str(opt.out/"TZ-Infectes-v1.png")
    bpy.ops.render.render(write_still=True)
