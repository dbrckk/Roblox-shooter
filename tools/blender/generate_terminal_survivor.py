"""Original Terminal Zero dock operator and matched wrist-pivoted view arms."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

p = argparse.ArgumentParser()
p.add_argument("--out", type=Path, required=True)
p.add_argument("--no-render", action="store_true")
args = p.parse_args(sys.argv[sys.argv.index("--") + 1:])
args.out.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
bpy.context.preferences.filepaths.save_version = 0

COLORS = dict(
    navy=(.075,.17,.22), seam=(.038,.086,.105), teal=(.13,.37,.40),
    chalk=(.76,.81,.74), orange=(.88,.42,.14), apricot=(.96,.68,.34),
    slate=(.16,.22,.25), tire=(.061,.080,.089), pewter=(.32,.40,.42),
    visor=(.09,.24,.31), glint=(.40,.64,.68), clip=(.54,.59,.56),
)
tiles = {n: (i % 8, i // 8) for i, n in enumerate(COLORS)}
img = bpy.data.images.new("TZ dock operator palette", 128, 128, alpha=False)
rgba = [.09,.09,.09,1.] * (128*128)
for name, (tx, ty) in tiles.items():
    for y in range(ty*16, (ty+1)*16):
        for x in range(tx*16, (tx+1)*16):
            k = (y*128+x)*4
            rgba[k:k+4] = (*COLORS[name], 1.)
img.pixels.foreach_set(rgba)
img.file_format = "PNG"
img.pack()
mat = bpy.data.materials.new("TZ dock operator textile and equipment")
mat.use_nodes = True
nodes = mat.node_tree.nodes
bs = nodes.get("Principled BSDF")
bs.inputs["Roughness"].default_value = .78
image = nodes.new("ShaderNodeTexImage")
image.image = img
image.interpolation = "Closest"
mat.node_tree.links.new(image.outputs["Color"], bs.inputs["Base Color"])


def finish(group, ob, name, color):
    ob.name = name
    ob.data.materials.append(mat)
    for layer in list(ob.data.uv_layers):
        ob.data.uv_layers.remove(layer)
    uv = ob.data.uv_layers.new(name="Dock palette")
    tx, ty = tiles[color]
    for face in ob.data.polygons:
        for i,k in enumerate(face.loop_indices):
            a = math.tau*i/face.loop_total
            uv.data[k].uv = ((tx+.5+.22*math.cos(a))/8,(ty+.5+.22*math.sin(a))/8)
    group.append(ob)


def slab(group, name, pos, size, color, chamfer=.035, tilt=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    ob = bpy.context.object
    ob.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = ob.modifiers.new("Worn bevel", "BEVEL")
    b.width, b.segments = chamfer, 1
    bpy.ops.object.modifier_apply(modifier=b.name)
    ob.rotation_euler.y = tilt
    finish(group, ob, name, color)


def loft(group, name, rings, color, sides=8):
    verts, faces = [], []
    for z,x,y,rx,ry in rings:
        for i in range(sides):
            a=(i+.5)*math.tau/sides
            c,s=math.cos(a),math.sin(a)
            verts.append((x+rx*math.copysign(abs(c)**.65,c), y+ry*math.copysign(abs(s)**.65,s), z))
    faces.append(tuple(reversed(range(sides))))
    for row in range(len(rings)-1):
        for i in range(sides):
            j=(i+1)%sides
            faces.append((row*sides+i,row*sides+j,(row+1)*sides+j,(row+1)*sides+i))
    faces.append(tuple(range(len(verts)-sides, len(verts))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    finish(group, ob, name, color)


def join(group, name, pivot):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in group:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = group[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ob.name = name
    ob.data.name = name+"_MESH"
    return ob


def export(objects, name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(args.out/name), export_format="GLB",
                              use_selection=True, export_animations=False)


# Blender Z up, -Y front. The full figure shares the established R6 origins.
torso,head=[],[]
loft(torso,"Heavy dock coverall",[(2,0,.03,.69,.37),(2.28,0,.02,.78,.42),
     (3.15,0,0,.91,.45),(3.70,0,.01,.92,.44),(3.96,0,.01,.51,.34)],"navy")
loft(torso,"Overlapping rescue vest",[(2.40,0,-.078,.71,.40),(2.67,0,-.084,.78,.47),
     (3.53,0,-.064,.84,.48),(3.80,0,-.019,.65,.41)],"teal")
slab(torso,"Center storm flap",(0,-.538,3.10),(.1,.088,1.22),"seam")
slab(torso,"Webbing waist",(0,-.027,2.38),(1.60,.91,.17),"seam")
slab(torso,"Rescue buckle",(0,-.50,2.38),(.26,.12,.15),"clip")
slab(torso,"Utility case",(.38,-.50,2.76),(.49,.22,.43),"slate",.058)
slab(torso,"Chest lamp",(-.42,-.57,3.32),(.34,.21,.23),"slate")
slab(torso,"Lamp face",(-.42,-.683,3.32),(.24,.022,.10),"glint",.018)
slab(torso,"Packed response bag",(0,.50,3.09),(1.27,.53,1.28),"slate",.14)
slab(torso,"Bag cap",(0,.715,3.54),(1.11,.26,.26),"orange",.065)
slab(torso,"Bag pull",(0,.805,3.14),(.115,.08,.28),"chalk")
for s in (-1,1):
    slab(torso,"Vest tape",(s*.50,-.54,3.63),(.54,.043,.115),"chalk",.02,s*.12)
    slab(torso,"Bag strap",(s*.60,.29,3.69),(.18,.61,.49),"seam",.06,s*.10)

loft(head,"Helmet rim",[(4.26,0,0,.53,.42),(4.38,0,0,.63,.54),
     (4.51,0,0,.64,.56)],"seam")
loft(head,"Composite helmet",[(4.48,0,.015,.64,.54),(4.68,0,.03,.67,.53),
     (4.96,0,.055,.59,.46),(5.13,0,.06,.42,.36),(5.18,0,.06,.24,.22)],"chalk",10)
loft(head,"Closed face shield",[(4.28,0,-.39,.38,.24),(4.49,0,-.42,.54,.24),
     (4.68,0,-.39,.55,.23),(4.78,0,-.34,.49,.20)],"visor",8)
slab(head,"Visor reflection",(-.16,-.65,4.632),(.40,.024,.044),"glint",.011,-.06)
slab(head,"Helmet crown stripe",(0,-.085,5.12),(.20,.59,.105),"orange",.03)
slab(head,"Helmet lower seal",(0,-.384,4.25),(.74,.37,.15),"slate",.05)
slab(head,"Radio housing",(-.60,.051,4.57),(.21,.36,.33),"slate",.06)
slab(head,"Radio marker",(-.69,.035,4.66),(.048,.18,.088),"orange",.018)

actor=[join(torso,"TZ_OPERATOR_TORSO",(0,0,3)),join(head,"TZ_OPERATOR_HEAD",(0,0,4.5))]
view=[]
for s,side in ((-1,"LEFT"),(1,"RIGHT")):
    upper,lower,leg=[],[],[]
    x=s*1.40
    loft(upper,"Shoulder and elbow",[(2.72,x,0,.26,.29),(2.97,x,0,.33,.32),
         (3.45,s*1.28,0,.39,.39),(3.77,s*1.20,.02,.34,.33),(3.87,s*1.13,.02,.24,.25)],"navy")
    slab(upper,"Capped shoulder",(s*1.37,-.01,3.61),(.69,.76,.30),"orange",.093,s*.18)
    slab(upper,"Upper sleeve patch",(s*1.43,-.365,3.30),(.25,.055,.195),"chalk",.025)
    # Copy the same forearm and glove geometry into a viewmodel at the wrist.
    wrist=Vector((x,-.026,2.33))
    loft(lower,"Tapered lower sleeve",[(2.31,x,-.032,.245,.242),(2.49,x,-.018,.28,.272),
         (2.76,x,0,.29,.30),(2.98,x,0,.285,.295)],"teal")
    slab(lower,"Sleeve retaining band",(x,-.020,2.44),(.54,.54,.13),"seam",.05)
    slab(lower,"Reflective cuff",(x,-.027,2.395),(.48,.53,.075),"orange",.024)
    loft(lower,"Glove",[(1.94,x,-.025,.18,.163),(2.07,x,-.034,.23,.201),
         (2.21,x,-.023,.24,.213),(2.39,x,-.026,.218,.204)],"tire")
    slab(lower,"Thumb",(x-s*.19,-.09,2.17),(.16,.27,.25),"slate",.046,s*.19)
    slab(lower,"Knuckle shield",(x,-.212,2.117),(.374,.096,.157),"pewter",.039)
    slab(lower,"Glove fastener",(x,-.238,2.275),(.14,.047,.063),"clip",.013)
    if s<0:
        slab(lower,"Wrist instrument case",(x,-.30,2.63),(.33,.145,.235),"seam",.042)
        slab(lower,"Wrist instrument face",(x,-.381,2.63),(.21,.026,.122),"glint",.023)
    else:
        slab(lower,"Forearm protective plate",(x,-.292,2.68),(.34,.09,.33),"slate",.064)
    # With +Z pointing from wrist to elbow on the body, use -90 degrees
    # so fingers point toward Blender -Y (glTF +Z in the export).
    rotation=Matrix.Rotation(-math.pi/2,4,"X")
    anchor=Vector((s*.44,0,0))
    transform=Matrix.Translation(anchor) @ rotation @ Matrix.Translation(-wrist)
    clips=[]
    bpy.context.view_layer.update()
    for ob in lower:
        copy=ob.copy()
        copy.data=ob.data.copy()
        bpy.context.collection.objects.link(copy)
        copy.matrix_world=transform @ ob.matrix_world
        clips.append(copy)
    view.append(join(clips,"TZ_VIEW_"+side,anchor))
    actor.append(join(upper+lower,"TZ_OPERATOR_"+side+"_ARM",(s*1.5,0,3)))

    x=s*.48
    loft(leg,"Work trousers",[(.30,x,.05,.31,.30),(.70,x,.06,.32,.31),
         (1.14,x,.01,.38,.35),(1.70,x,.035,.43,.38),(2.15,x,.033,.41,.39)],"navy")
    slab(leg,"Boot outsole",(x,-.14,.11),(.73,1.02,.22),"tire",.064)
    slab(leg,"Boot upper",(x,-.12,.34),(.68,.94,.46),"slate",.095)
    slab(leg,"Boot toe shield",(x,-.48,.29),(.64,.36,.30),"seam",.071)
    slab(leg,"Knee guard",(x,-.33,1.13),(.53,.19,.49),"slate",.08,s*.1)
    slab(leg,"Ankle visibility strip",(x,-.30,.62),(.53,.097,.100),"chalk",.023)
    actor.append(join(leg,"TZ_OPERATOR_"+side+"_LEG",(s*.5,0,1)))

export(actor,"TZ-operator-v1.glb")
export(view,"TZ-view-arms-v1.glb")
for name, objects in (("Survivant R6",actor),("Avant-bras FPS • repères poignets",view)):
    col=bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    for ob in objects:
        for old in list(ob.users_collection):
            old.objects.unlink(ob)
        col.objects.link(ob)
# Keep both assets visible side by side in the editable review file.
for ob in view:
    ob.location += Vector((2.72,0,2.57))
bpy.ops.wm.save_as_mainfile(filepath=str(args.out/"TZ-Survivant-v1.blend"))

if not args.no_render:
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=36
    scene.cycles.use_denoising=False
    scene.world.color=(.20,.20,.20)
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage=1100,840,100
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.004))
    floor=bpy.data.materials.new("Midnight loading dock")
    floor.diffuse_color=(.028,.051,.064,1)
    bpy.context.object.data.materials.append(floor)

    def aim(ob, at):
        ob.rotation_euler=(Vector(at)-ob.location).to_track_quat("-Z","Y").to_euler()

    def lamp(name, pos, color, strength, size):
        lamp=bpy.data.lights.new(name,"AREA")
        lamp.color,lamp.energy,lamp.size=color,strength,size
        ob=bpy.data.objects.new(name,lamp)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(.9,0,2.7))

    lamp("Cold dock skylight",(-5,-6,9),(.80,.92,1),1500,7)
    lamp("Amber bounce",(6,-4,6),(1,.79,.60),1050,5)
    lamp("Light behind bay door",(0,4,7),(.56,.82,1),1350,5)
    lens=bpy.data.cameras.new("Operator and glove detail")
    cam=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(cam)
    cam.location=(7,-15,8.5)
    lens.type,lens.ortho_scale="ORTHO",8.0
    aim(cam,(1.02,0,2.6))
    scene.camera=cam
    scene.render.filepath=str(args.out/"TZ-Survivant-v1.png")
    bpy.ops.render.render(write_still=True)
