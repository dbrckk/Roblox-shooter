"""Original Terminal Zero Dockbreaker, segmented at existing R6 pivots.

Usage: blender -b -t 6 --python tools/blender/generate_terminal_breaker.py -- --out /tmp/terminal-breaker
No external models, textures or audio. A local render is optional.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

args = argparse.ArgumentParser()
args.add_argument("--out", type=Path, required=True)
args.add_argument("--no-render", action="store_true")
opt = args.parse_args(sys.argv[sys.argv.index("--") + 1 :])
opt.out.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.context.scene.unit_settings.system = "NONE"


def material(name, color, roughness, metallic=0, emission=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    pbr = mat.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = (*color, 1)
    pbr.inputs["Roughness"].default_value = roughness
    pbr.inputs["Metallic"].default_value = metallic
    if emission:
        pbr.inputs["Emission Color"].default_value = (*color, 1)
        pbr.inputs["Emission Strength"].default_value = emission
    return mat


fabric = material("01 / Slate workwear", (.046, .075, .088), .94)
leather = material("02 / Oiled rubber", (.016, .025, .029), .81)
armor = material("03 / Weathered safety amber", (.71, .29, .046), .53, .28)
steel = material("04 / Oxide gray steel", (.145, .19, .20), .48, .58)
rib = material("05 / Ash canvas", (.139, .155, .13), .90)
visor = material("06 / Black respirator glass", (.009, .021, .023), .32, .35)
signal = material("07 / Dying amber slit", (1.0, .28, .031), .38, .08, .9)
strap = material("08 / Aged oxblood webbing", (.22, .066, .035), .87)
paint = material("09 / Ivory stencil", (.72, .62, .40), .69)

groups = {
    "TZ_BREAKER_TORSO": (0, 0, 3),
    "TZ_BREAKER_HEAD": (0, 0, 4.5),
    "TZ_BREAKER_LEFT_ARM": (-1.5, 0, 3),
    "TZ_BREAKER_RIGHT_ARM": (1.5, 0, 3),
    "TZ_BREAKER_LEFT_LEG": (-.5, 0, 1),
    "TZ_BREAKER_RIGHT_LEG": (.5, 0, 1),
}
parts = {name: [] for name in groups}


def add(group, obj, mat, name):
    obj.name = name
    obj.data.materials.append(mat)
    parts[group].append(obj)
    return obj


def loft(group, name, rings, mat, sides=8, power=.86, angle=math.pi/8):
    verts, faces = [], []
    for z, cx, cy, rx, ry in rings:
        for i in range(sides):
            a = i * 2 * math.pi / sides + angle
            x, y = math.cos(a), math.sin(a)
            verts.append((cx + rx * math.copysign(abs(x)**power, x),
                          cy + ry * math.copysign(abs(y)**power, y), z))
    faces.append(tuple(reversed(range(sides))))
    for row in range(len(rings)-1):
        for i in range(sides):
            j = (i+1) % sides
            faces.append((row*sides+i, row*sides+j, (row+1)*sides+j, (row+1)*sides+i))
    faces.append(tuple(range((len(rings)-1)*sides, len(rings)*sides)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return add(group, obj, mat, name)


def plate(group, name, loc, size, mat, bevel=.05, rot=(0, 0, 0), steps=1):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    ob = bpy.context.object
    ob.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = ob.modifiers.new("Machined bevel", "BEVEL")
    b.width, b.segments = bevel, steps
    bpy.ops.object.modifier_apply(modifier=b.name)
    ob.rotation_euler = rot
    return add(group, ob, mat, name)


def connector(group, name, start, end, radius, mat, verts=8):
    va, vb = Vector(start), Vector(end)
    delta = vb-va
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=delta.length,
                                       location=(va+vb)/2)
    ob = bpy.context.object
    ob.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return add(group, ob, mat, name)


body, head, la, ra, ll, rl = groups
loft(body, "Hauler overalls", [
    (1.99,0,.03,.69,.38),(2.28,0,.02,.78,.49),(2.8,0,.02,.90,.53),
    (3.47,0,.01,1.00,.55),(3.86,0,0,.91,.45),(4.03,0,0,.62,.34)], fabric, 10, .80)
loft(body, "Collar gasket", [(3.67,0,-.01,.57,.34),(3.89,0,-.03,.55,.39),(4.12,0,-.01,.45,.32)], leather)
plate(body, "Load-bearing abdomen flap", (0,-.443,2.75), (1.44,.14,.53), rib, .09)
plate(body, "Split chest guard L", (-.41,-.49,3.33), (.70,.30,.71), steel, .12, (0,-.13,-.04),2)
plate(body, "Split chest guard R", (.39,-.50,3.26), (.65,.29,.61), armor, .10, (0,.16,.04))
plate(body, "Diagonal utility harness", (-.31,-.68,3.36), (.15,.10,1.40), strap, .03, (0,-.31,0))
for i in range(3):
    plate(body,"Stamped relief",(.38,-.658,3.06+i*.145),(.36,.055,.049),leather,.017)
plate(body,"Central harness buckle",(-.16,-.63,2.47),(.32,.15,.25),steel,.05)
plate(body,"Waist webbing",(0,-.012,2.35),(1.54,.99,.17),leather,.07)
plate(body,"Breathing pack",(0,.56,3.22),(1.18,.43,.98),leather,.13)
for s in (-1,1):
    connector(body,"Backpack canister",(s*.40,.65,2.75),(s*.40,.73,3.65),.23,steel)
    connector(body,"Canister cap",(s*.40,.73,3.62),(s*.40,.73,3.75),.19,armor)

loft(head, "Dent-cut industrial helmet", [
    (4.11,0,0,.56,.34),(4.30,0,-.035,.74,.43),(4.68,-.018,.02,.81,.51),
    (4.90,-.055,.046,.73,.47),(5.09,-.09,.062,.56,.37),
    (5.16,-.09,.065,.37,.31)], steel,10,.82)
plate(head, "Amber split brow", (-.10,-.418,4.89), (1.32,.19,.28), armor,.10,(.09,.09,0),2)
plate(head, "Deep visor", (.015,-.493,4.68), (1.26,.17,.37), visor,.09,(0,-.07,0),2)
plate(head, "Slit L", (-.28,-.579,4.7), (.38,.036,.088), signal,.022, (0,-.08,0))
plate(head, "Slit R", (.275,-.579,4.65), (.41,.036,.083), signal,.021, (0,.09,0))
plate(head, "Broken bridge", (.018,-.565,4.68), (.16,.13,.43), armor,.04,(0,-.22,0))
plate(head, "Respirator guard", (.03,-.47,4.33), (.82,.32,.38), leather,.09)
for s in (-1,1):
    connector(head,"Filter housing",(s*.36,-.46,4.33),(s*.41,-.68,4.33),.17,steel,10)
    connector(head,"Filter ring",(s*.41,-.656,4.33),(s*.43,-.723,4.33),.134,rib,10)
for x in (-.11,0,.11):
    plate(head,"Vent tooth",(x,-.65,4.32),(.043,.056,.136),steel,.015)

for s, arm in ((-1,la),(1,ra)):
    x=s*1.52
    loft(arm,"Work sleeve", [(2.27,x,-.13,.37,.31),(2.52,x,-.055,.40,.34),
        (2.90,s*1.46,0,.38,.36),(3.25,s*1.37,.03,.45,.41),
        (3.63,s*1.36,.00,.44,.40),(3.85,s*1.29,.04,.32,.30)],fabric)
    loft(arm,"Offset plated shoulder",[(3.3,s*1.38,.025,.5,.38),
        (3.54,s*1.57,.013,.59 if s<0 else .49,.48),
        (3.83,s*1.52,.04,.56 if s<0 else .48,.43),
        (4.03,s*1.38,.06,.37,.33),(4.08,s*1.28,.071,.22,.25)],armor if s<0 else steel,8,.70)
    for k in range(3 if s<0 else 2):
        plate(arm,"Raised shoulder strip",(s*(1.27+.20*k),-.409,3.70-.072*k),
              (.104,.081,.43),paint if s<0 else strap,.026,(.06,s*.33,0))
    plate(arm,"Wide wrist shroud",(x,-.027,2.59),(.81,.75,.45),steel,.1,(.11,0,0))
    loft(arm,"Reinforced glove",[(1.94,x,-.12,.28,.26),(2.06,x,-.17,.40,.33),
        (2.32,x,-.12,.40,.31),(2.43,x,-.09,.32,.28)],leather)
    plate(arm,"Lining over knuckles",(x,-.409,2.17),(.61,.18,.23),armor if s>0 else rib,.055)
    plate(arm,"Offset thumb",(x-s*.33,-.28,2.18),(.24,.23,.31),leather,.07,(0,s*.22,0))

for s, leg in ((-1,ll),(1,rl)):
    x=s*.48
    loft(leg,"Overalls leg",[(.36,x,.034,.31,.33),(.55,x,.04,.38,.35),
        (1.06,x,-.02,.37,.37),(1.48,x,.035,.43,.42),(1.95,x,.032,.45,.43),(2.14,x,.022,.42,.40)],fabric)
    plate(leg,"Folded thigh utility bag",(x+s*.22,-.285,1.59),(.44,.25,.53),rib,.09,(0,s*.07,0))
    plate(leg,"Knee protector",(x,-.362,.96),(.66,.27,.54),armor if s>0 else steel,.11,(.07,-s*.12,0),2)
    plate(leg,"Black toe shank",(x,-.142,.24),(.89,1.07,.42),leather,.12)
    plate(leg,"Protective toe cap",(x,-.525,.265),(.80,.41,.32),steel,.09,steps=2)
    plate(leg,"Traction outsole",(x,-.142,.078),(.91,1.10,.156),leather,.055)
    plate(leg,"Ankle restraint",(x,-.22,.47),(.66,.71,.18),strap,.06)

actors = []
for name, anchor in groups.items():
    # Keep one named object per joint; the source and GLB preserve equal origins.
    bpy.ops.object.select_all(action="DESELECT")
    for item in parts[name]:
        item.select_set(True)
    bpy.context.view_layer.objects.active = parts[name][0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = name
    ob.data.name = name + "_MESH"
    bpy.context.scene.cursor.location = anchor
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    actors.append(ob)

triangles = {}
for obj in actors:
    obj.data.calc_loop_triangles()
    triangles[obj.name] = len(obj.data.loop_triangles)
count = sum(triangles.values())
assert len(actors)==6 and count<=3600, triangles
bpy.ops.object.select_all(action="DESELECT")
for ob in actors:
    ob.select_set(True)
bpy.context.view_layer.objects.active = actors[0]
bpy.ops.export_scene.gltf(filepath=str(opt.out/"TZ-Brise-quai-v1.glb"),export_format="GLB",
                          use_selection=True, export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=str(opt.out/"TZ-Brise-quai-v1.blend"))
(opt.out/"TZ-Brise-quai-v1.json").write_text(json.dumps({
    "id":"TZ_BREAKER_V1","license":"Original project asset; no third-party inputs.",
    "source":"tools/blender/generate_terminal_breaker.py",
    "triangles":count,"triangles_by_group":triangles,"blender_joint_origins":groups,
    "blender_forward":"-Y","up":"+Z","stage":"Offline visual asset; Roblox import and fit pending",
    "textures":"No external textures; 9 shared material swatches."
},indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if not opt.no_render:
    # Render props are created strictly after exporting/saving the asset.
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 880, 960, 100
    scene.world.color = (.13,.13,.13)
    floor = material("Presentation floor",(.026,.043,.052),.87)
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.025))
    bpy.context.object.data.materials.append(floor)

    def aim(obj, point):
        obj.rotation_euler = (Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()

    def area(name, pos, color, energy, size):
        lamp=bpy.data.lights.new(name,"AREA")
        lamp.energy,lamp.color,lamp.shape,lamp.size=energy,color,"DISK",size
        ob=bpy.data.objects.new(name,lamp)
        scene.collection.objects.link(ob)
        ob.location=pos
        aim(ob,(0,0,2.55))

    area("Loading shed key", (4,-7,8), (1,.81,.63), 1100, 5)
    area("Open bay fill", (-5,-5,4.5), (.51,.76,1), 700, 5.5)
    area("Loading stripe rim", (-2,4,7), (1,.47,.21), 1250, 4)
    camera_data=bpy.data.cameras.new("Art review")
    camera=bpy.data.objects.new("Art review",camera_data)
    scene.collection.objects.link(camera)
    camera.location=(7.1,-13,7.4)
    camera_data.type,camera_data.ortho_scale="ORTHO",6.55
    aim(camera,(0,0,2.56))
    scene.camera=camera
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=str(opt.out/"TZ-Brise-quai-v1.png")
    bpy.ops.render.render(write_still=True)
