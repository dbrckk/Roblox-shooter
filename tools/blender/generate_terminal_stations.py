"""Original dock supply stations with one housing and one separately addressable lens.

blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_stations.py -- --out /tmp/terminal-objectives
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
a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
a.out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.context.preferences.filepaths.save_version=0
bpy.context.scene.unit_settings.system="NONE"

COLORS={
    "shell":(.105,.157,.171),"edge":(.23,.282,.276),"steel":(.36,.43,.428),"ink":(.04,.053,.054),
    "hazard":(.88,.52,.157),"ivory":(.82,.78,.62),"rust":(.41,.208,.091),"relay":(.20,.30,.275),
    "turq":(.185,.51,.49),"glass":(.062,.185,.184),"rubber":(.078,.08,.066),"primer":(.48,.25,.16),
    "paper":(.55,.53,.42),"warm":(.59,.43,.227),
}
S=128
N=4
T=S//N
image=bpy.data.images.new("TZ common objective pigments",width=S,height=S,alpha=False)
pix=[.1,.1,.1,1.]*(S*S)
uvs={}
for i,(key,color) in enumerate(COLORS.items()):
    x,y=i%N*T,i//N*T
    uvs[key]=((i%N+.5)/N,(i//N+.5)/N)
    for iy in range(y,y+T):
        for ix in range(x,x+T):
            off=(iy*S+ix)*4
            pix[off:off+4]=[*color,1.]
image.pixels.foreach_set(pix)
image.file_format="PNG"
image.pack()

shell=bpy.data.materials.new("TZ / Painted steel atlas")
shell.use_nodes=True
pbr=shell.node_tree.nodes.get("Principled BSDF")
pbr.inputs["Roughness"].default_value=.63
pbr.inputs["Metallic"].default_value=.25
tex=shell.node_tree.nodes.new("ShaderNodeTexImage")
tex.image=image
tex.interpolation="Closest"
shell.node_tree.links.new(tex.outputs["Color"],pbr.inputs["Base Color"])


def lens_mat(name,color):
    mat=bpy.data.materials.new("TZ lens / "+name)
    mat.diffuse_color=(*color,1)
    mat.use_nodes=True
    node=mat.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value=(*color,1)
    node.inputs["Emission Color"].default_value=(*color,1)
    node.inputs["Emission Strength"].default_value=.7
    node.inputs["Roughness"].default_value=.26
    return mat


AMBER=lens_mat("amber",(1,.44,.10))
MINT=lens_mat("mint",(.19,1,.75))


def put(group,ob,shade):
    if not isinstance(shade,str):
        ob.data.materials.append(shade)
    else:
        ob.data.materials.append(shell)
        for old in list(ob.data.uv_layers):
            ob.data.uv_layers.remove(old)
        uv=ob.data.uv_layers.new(name="TZ palette")
        uv.active_render=True
        u,v=uvs[shade]
        for face in ob.data.polygons:
            for i,k in enumerate(face.loop_indices):
                angle=2*math.pi*i/len(face.loop_indices)
                uv.data[k].uv=(u+.06*math.cos(angle),v+.06*math.sin(angle))
    group.append(ob)
    return ob


def box(group,name,pos,size,shade,b=.03,angle=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    ob=bpy.context.object
    ob.name=name
    ob.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if b:
        m=ob.modifiers.new("Machined bevel","BEVEL")
        m.width,m.segments=b,1
        bpy.ops.object.modifier_apply(modifier=m.name)
    ob.rotation_euler=angle
    return put(group,ob,shade)


def tube(group,name,start,end,radius,shade,verts=8):
    va,vb=Vector(start),Vector(end)
    d=vb-va
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=radius,depth=d.length,location=(va+vb)/2)
    ob=bpy.context.object
    ob.name=name
    ob.rotation_euler=d.to_track_quat("Z","Y").to_euler()
    return put(group,ob,shade)


def join(group,name,pivot):
    bpy.ops.object.select_all(action="DESELECT")
    for item in group:
        item.select_set(True)
    bpy.context.view_layer.objects.active=group[0]
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    ob=bpy.context.object
    ob.name,ob.data.name=name,name+"_MESH"
    bpy.context.scene.cursor.location=pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ob.data.calc_loop_triangles()
    return ob


def aid(h,l):
    box(h,"Aid cabinet plinth",(0,0,.13),(4.34,1.93,.26),"ink",.11)
    box(h,"Painted aid chest",(0,.05,1.51),(3.96,1.68,2.52),"relay",.18)
    box(h,"Pale inset double door",(0,-.806,1.54),(3.54,.20,1.92),"ivory",.12)
    box(h,"Door split",(0,-.928,1.54),(.063,.042,1.70),"ink",.012)
    box(h,"Cross display field",(-.88,-.93,1.57),(1.2,.085,1.15),"relay",.07)
    box(h,"Cross vertical",(-.88,-.991,1.57),(.30,.078,.83),"ivory",.024)
    box(h,"Cross horizontal",(-.88,-.991,1.57),(.82,.078,.30),"ivory",.024)
    box(h,"Sterile label field",(.90,-.925,1.69),(1.25,.04,.32),"paper",.02)
    box(h,"Dispenser hatch",(.84,-.918,1.23),(1.43,.10,.39),"ink",.068)
    box(h,"Hatch handle",(.85,-.982,1.23),(.53,.095,.105),"steel",.029)
    box(h,"Rounded sterile canopy",(0,-.08,2.86),(4.24,1.80,.28),"ivory",.08)
    box(h,"Status lens framing",(1.42,-.57,2.61),(.69,.26,.23),"shell",.047)
    box(l,"Medical status lens",(1.42,-.729,2.616),(.47,.077,.124),MINT,.027)
    return (1.42,-.729,2.616)


def armor(h,l):
    box(h,"Armory base",(0,0,.11),(4.35,1.93,.22),"ink",.095)
    box(h,"Reinforced rack body",(0,.17,1.53),(4.02,1.58,2.68),"shell",.115)
    box(h,"Dark armor panel",(0,-.693,1.58),(3.63,.18,2.34),"ink",.095)
    for s in (-1,1):
        box(h,"Raised frame rail",(s*1.88,-.74,1.52),(.18,.22,2.52),"steel",.044)
        box(h,"Shoulder plane",(s*.49,-.855,2.11),(.71,.34,.44),"steel",.095,(0,s*.27,0))
        box(h,"Recessed hanging strap",(s*.66,-.934,1.43),(.16,.135,1.17),"rubber",.035,(0,s*.24,0))
    box(h,"Broad angular plate",(0,-.914,1.56),(1.5,.30,.90),"turq",.16)
    box(h,"Lower segmented plate",(0,-.923,1.04),(1.08,.29,.26),"steel",.072)
    box(h,"Material reinforcement",(0,-1.081,1.61),(.68,.045,.112),"glass",.026)
    box(h,"Hard canopy",(0,.015,2.91),(4.30,1.84,.18),"edge",.07)
    box(h,"Status backing",(-1.40,-.858,2.36),(.55,.103,.25),"steel",.037)
    box(l,"Armor status lens",(-1.40,-.925,2.36),(.397,.066,.136),MINT,.027)
    return (-1.40,-.925,2.36)


def supply(h,l):
    box(h,"Rack foot",(0,0,.103),(4.36,1.87,.206),"ink",.083)
    box(h,"Supply cabinet",(0,.055,1.55),(3.96,1.65,2.83),"shell",.115)
    box(h,"Receiving recess",(0,-.823,1.66),(3.52,.20,2.24),"ink",.12)
    for s in (-1,1):
        box(h,"Protective side rib",(s*1.88,-.704,1.52),(.24,.26,2.48),"steel",.05)
    for i,z in enumerate((.712,1.31,1.908)):
        box(h,"Supply drawer "+str(i),(0,-.913,z),(3.12,.23,.49),"edge" if i%2==0 else "relay",.06)
        box(h,"Drawer pull "+str(i),(0,-1.053,z),(.88,.16,.13),"ink",.03)
        box(h,"Drawer label strip "+str(i),(-1.1,-1.039,z),(.44,.028,.12),"warm",.012)
    box(h,"Rack canopy",(0,-.028,2.925),(4.28,1.86,.15),"hazard",.065)
    box(h,"Top label slot",(-.47,-.894,2.53),(2.09,.075,.22),"paper",.028)
    box(h,"Drawer status frame",(1.13,-.915,2.57),(.58,.14,.25),"ink",.04)
    box(l,"Supply status lens",(1.13,-1.003,2.57),(.40,.062,.141),AMBER,.026)
    return (1.13,-1.003,2.57)

entries=[("AID",aid,720,0),("ARMOR",armor,820,0),("SUPPLY",supply,900,0)]
manifest={}
actors=[]
for key,fn,budget,_ in entries:
    sc,lights=[],[]
    lens_pivot=fn(sc,lights)
    group=[join(sc,"TZ_"+key+"_BODY",(0,0,0)),join(lights,"TZ_"+key+"_LENS",lens_pivot)]
    count=sum(len(o.data.loop_triangles) for o in group)
    assert count<=budget,(key,count)
    path=a.out/f"TZ-{key.lower()}-v1.glb"
    bpy.ops.object.select_all(action="DESELECT")
    for ob in group:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,export_animations=False)
    manifest[key]={"filename":path.name,"triangles":count,"pivot_blender":[0,0,0],
                   "lens_pivot_blender":lens_pivot,"sha256":hashlib.sha256(path.read_bytes()).hexdigest()}
    actors.append(group)

for i,(key,_,_,_) in enumerate(entries):
    group=bpy.data.collections.new(key)
    bpy.context.scene.collection.children.link(group)
    for obj in actors[i]:
        for old in list(obj.users_collection):
            old.objects.unlink(obj)
        group.objects.link(obj)
        obj.location.x+=(-4.75,0,4.75)[i]

bpy.ops.wm.save_as_mainfile(filepath=str(a.out/"TZ-Postes-v1.blend"))
(a.out/"TZ-Postes-v1.json").write_text(json.dumps({
    "license":"Original project models and local generated atlas; no third-party inputs.",
    "source":"tools/blender/generate_terminal_stations.py",
    "status":"Offline only; no verified Studio import.",
    "assets":manifest
},indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if not a.no_render:
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=36
    scene.cycles.use_denoising=False
    scene.world.color=(.09,.105,.116)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1320,610,100
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.014))
    floor=bpy.data.materials.new("Workshop floor")
    floor.diffuse_color=(.038,.052,.054,1)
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

    light("Workshop softbox",(-4,-7,7),(-1,0,2),(.85,.96,1),1200,5.5)
    light("Extraction pool",(6,-4,5),(1,0,2),(1,.82,.60),800,4)
    light("Rim edge",(1,4,7),(0,0,2),(.44,.94,1),950,5)
    data=bpy.data.cameras.new("Objective props")
    camera=bpy.data.objects.new(data.name,data)
    scene.collection.objects.link(camera)
    camera.location=(2.0,-20,7.5)
    data.type,data.ortho_scale="ORTHO",15.75
    aim(camera,(0,0,1.46))
    scene.camera=camera
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=str(a.out/"TZ-Postes-v1.png")
    bpy.ops.render.render(write_still=True)
