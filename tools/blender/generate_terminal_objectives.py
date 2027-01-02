"""Original dock objectives with one housing and one separately addressable lens.

blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_objectives.py -- --out /tmp/terminal-objectives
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


def relay(h,l):
    box(h,"Mounting plinth",(0,0,.14),(2.36,1.48,.28),"ink",.075)
    box(h,"Pressed access cabinet",(0,.05,1.97),(2.23,1.29,3.55),"relay",.15)
    for s in (-1,1):
        box(h,"Machined vertical flange",(s*.99,-.48,1.95),(.19,.28,3.32),"edge",.044)
        box(h,"Top armored cheek",(s*.83,-.024,3.62),(.36,1.15,.42),"steel",.084)
        box(h,"Bottom vent side",(s*.61,-.632,.57),(.14,.08,.45),"ink",.019)
    box(h,"Deep black control plate",(0,-.624,2.50),(1.54,.19,1.51),"ink",.08)
    box(h,"Recessed sign blank",(0,-.728,2.98),(1.21,.025,.31),"paper",.02)
    box(h,"Contact indicator frame",(.40,-.737,2.39),(.65,.12,.43),"steel",.05)
    box(l,"Service lens",(.40,-.807,2.40),(.46,.036,.235),AMBER,.045)
    box(h,"Safety control actuator",(-.38,-.744,2.34),(.44,.16,.47),"hazard",.06,(0,-.27,0))
    box(h,"Actuator grip",(-.43,-.863,2.39),(.14,.12,.38),"ink",.025,(0,-.27,0))
    for z in (.47,.61,.75):
        box(h,"Pressed ventilation seam",(0,-.642,z),(1.02,.12,.048),"ink",.008)
    for x,z in ((-.76,1.08),(.76,1.08),(-.76,3.34),(.76,3.34)):
        tube(h,"Face rivet",(x,-.59,z),(x,-.673,z),.055,"steel",6)
    box(h,"Dust hood",(0,.022,3.876),(2.25,1.39,.248),"hazard",.071)
    return (.40,-.807,2.40)


def beacon(h,l):
    box(h,"Hex foot block",(0,0,.125),(2.62,1.58,.25),"ink",.13)
    box(h,"Power pedestal",(0,.03,.62),(1.76,1.12,.84),"shell",.13)
    box(h,"Terminal spine",(0,.048,1.90),(.70,.77,2.12),"steel",.08)
    box(h,"Front signal shutter",(0,-.39,1.51),(.98,.15,.80),"glass",.08)
    box(h,"Device sign blank",(0,-.48,1.52),(.75,.025,.23),"ivory",.03)
    for s in (-1,1):
        tube(h,"A-frame diagonal",(s*.94,-.12,.20),(s*.37,-.12,3.73),.14,"turq",6)
        box(h,"Readiness arm",(s*.65,-.05,3.45),(.45,.83,.33),"steel",.08,(0,-s*.22,0))
        box(h,"Crest wing",(s*.41,-.04,3.925),(.37,.95,.42),"shell",.065,(0,s*.14,0))
    box(h,"Lantern body",(0,-.02,3.50),(.88,.88,.84),"ink",.085)
    tube(l,"Lantern core",(0,-.036,3.26),(0,-.036,3.88),.51,MINT,12)
    box(h,"Lantern hat",(0,-.028,4.0),(1.49,1.0,.22),"turq",.072)
    tube(h,"Grounded finial",(0,.005,4.08),(0,.005,4.35),.105,"steel",8)
    return (0,-.036,3.57)


def marker(h,l):
    box(h,"Grip pad",(0,0,.065),(.82,.82,.13),"ink",.065)
    box(h,"Dock bollard body",(0,0,.67),(.58,.58,1.19),"shell",.09)
    box(h,"Slanted safety face",(0,-.283,.63),(.43,.11,.73),"hazard",.05,(.10,0,0))
    box(h,"Black chevron",(0,-.344,.65),(.25,.07,.092),"ink",.017,(0,.47,0))
    tube(l,"Stack lens",(0,0,1.25),(0,0,1.61),.28,MINT,8)
    tube(h,"Lens cap",(0,0,1.60),(0,0,1.71),.35,"steel",8)
    return (0,0,1.43)


entries=[
    ("RELAY",relay,900,1.95),
    ("BEACON",beacon,850,3.1),
    ("MARKER",marker,500,0.2),
]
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
        obj.location.x+=(-2.6,.68,2.97)[i]

bpy.ops.wm.save_as_mainfile(filepath=str(a.out/"TZ-Objectifs-v1.blend"))
(a.out/"TZ-Objectifs-v1.json").write_text(json.dumps({
    "license":"Original project models and local generated atlas; no third-party inputs.",
    "source":"tools/blender/generate_terminal_objectives.py",
    "status":"Offline only; no verified Studio import.",
    "assets":manifest
},indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if not a.no_render:
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=36
    scene.cycles.use_denoising=False
    scene.world.color=(.09,.105,.116)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1050,750,100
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
    camera.location=(5.2,-17,7.3)
    data.type,data.ortho_scale="ORTHO",8.5
    aim(camera,(-.2,0,2.05))
    scene.camera=camera
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=str(a.out/"TZ-Objectifs-v1.png")
    bpy.ops.render.render(write_still=True)
