"""Original run modules with one housing and one separately addressable lens.

blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_modules.py -- --out /tmp/terminal-objectives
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


ICE=lens_mat("ice",(.12,.62,1))


def coil(h,l):
    tube(h,"Tripod seat",(0,0,0),(0,0,.24),.83,"shell",12)
    tube(h,"Column insulator",(0,0,.23),(0,0,1.70),.34,"ink",10)
    for z in (.50,.81,1.12):
        bpy.ops.mesh.primitive_torus_add(major_segments=16,minor_segments=6,major_radius=.47,
                                         minor_radius=.10,location=(0,0,z))
        ob=bpy.context.object
        ob.name="Copper ring"
        put(h,ob,"rust" if z==.81 else "hazard")
    for x in (-.58,.58):
        box(h,"Protective side brace",(x,.04,.74),(.20,.35,1.18),"steel",.06,(0,-x*.29,0))
    tube(h,"Cap flange",(0,0,1.34),(0,0,1.58),.67,"shell",10)
    tube(l,"Pulse window",(0,0,1.57),(0,0,1.80),.37,AMBER,10)
    tube(h,"Lipped terminal cap",(0,0,1.79),(0,0,1.96),.54,"hazard",10)
    box(h,"Code tag",(0,-.741,.15),(.56,.14,.12),"ivory",.03)
    return (0,0,1.685)


def frost(h,l):
    box(h,"Ice cartridge foot",(0,0,.104),(1.54,1.36,.208),"ink",.09,(0,0,.28))
    tube(h,"Angled core holder",(0,0,.17),(0,0,.76),.59,"turq",6)
    for side in (-1,1):
        tube(h,"Ice cage diagonal",(side*.56,.18,.26),(side*.42,.12,1.58),.091,"steel",6)
        box(h,"Ice cartridge clamp",(side*.48,-.005,1.41),(.42,.88,.15),"glass",.045,(0,side*.32,0))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=(0,-.029,1.265))
    ob=bpy.context.object
    ob.name="Cryogenic crystal"
    ob.scale=(.54,.48,.86)
    ob.rotation_euler=(.06,.22,.46)
    put(l,ob,ICE)
    tube(h,"Upper hex lock",(0,0,1.77),(0,0,1.91),.54,"turq",6)
    box(h,"Cartridge plate",(0,-.628,.42),(.51,.092,.225),"ivory",.033)
    return (0,-.029,1.265)


def medic(h,l):
    box(h,"Medical module boot",(0,0,.09),(1.55,1.26,.18),"rubber",.08)
    box(h,"Rounded intervention case",(0,.031,.78),(1.63,1.28,1.31),"relay",.17)
    box(h,"Inset face",(0,-.611,.80),(1.34,.14,1.04),"ivory",.105)
    box(h,"Aid crest field",(0,-.705,.82),(1.07,.08,.82),"relay",.074)
    box(l,"Medical sign vertical",(0,-.766,.82),(.17,.067,.65),MINT,.025)
    box(l,"Medical sign horizontal",(0,-.767,.82),(.66,.068,.17),MINT,.025)
    for x in (-.40,.40):
        box(h,"Handle upright",(x,.035,1.56),(.17,.30,.40),"steel",.042)
    box(h,"Carry handle",(0,.035,1.75),(.97,.30,.17),"ink",.052)
    return (0,-.767,.82)


entries=[
    ("COIL",coil,900,0),
    ("FROST",frost,720,0),
    ("MEDIC",medic,650,0),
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
        obj.location.x+=(-2.32,0,2.32)[i]

bpy.ops.wm.save_as_mainfile(filepath=str(a.out/"TZ-Modules-v1.blend"))
(a.out/"TZ-Modules-v1.json").write_text(json.dumps({
    "license":"Original project models and local generated atlas; no third-party inputs.",
    "source":"tools/blender/generate_terminal_modules.py",
    "status":"Offline only; no verified Studio import.",
    "assets":manifest
},indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if not a.no_render:
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=28
    scene.cycles.use_denoising=False
    scene.world.color=(.09,.105,.116)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1060,620,100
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
    camera.location=(1.2,-12,5.3)
    data.type,data.ortho_scale="ORTHO",8.0
    aim(camera,(0,0,1.09))
    scene.camera=camera
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=str(a.out/"TZ-Modules-v1.png")
    bpy.ops.render.render(write_still=True)
