"""Render actual fitted GLBs for visual review. Never uploads anything.

blender -b --factory-startup --threads 4 --python-exit-code 1 \
    --python tools/blender/render_fitted_review.py -- --pack PACK --out PREVIEWS
"""
import argparse
from pathlib import Path
import sys

import bpy
from mathutils import Vector

SLOTS = ("short", "medium", "tall", "crate")


def aim(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat("-Z", "Y").to_euler()


def area(name, xyz, energy, size, color, point):
    light = bpy.data.lights.new(name, "AREA")
    light.energy, light.shape, light.size, light.color = energy, "DISK", size, color
    obj = bpy.data.objects.new(name, light)
    bpy.context.collection.objects.link(obj)
    obj.location = xyz
    aim(obj, point)


def render(glb, output, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(glb))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not meshes:
        raise ValueError(f"No mesh in {glb.name}")
    points = [obj.matrix_world @ Vector(corner) for obj in meshes for corner in obj.bound_box]
    height = max(v.z for v in points) - min(v.z for v in points)
    width = max(v.x for v in points) - min(v.x for v in points)
    focus = (0, 0, height*.50)
    factor = width/4
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -.01))
    floor = bpy.data.materials.new("Graphite stage")
    floor.use_nodes = True
    pbr = floor.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = (.085, .105, .13, 1)
    pbr.inputs["Roughness"].default_value = .79
    bpy.context.object.data.materials.append(floor)
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Neutral ambience")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.30, .34, .41, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = .35
    scene.world = world
    for name, pos, energy, size, color in (
        ("Key", (-2.8,-4.8,7.0), 650, 5, (1,.87,.72)),
        ("Fill", (6.0,-2.5,4.0), 570, 4, (.75,.85,1)),
        ("Rim", (2.0,4.0,6.0), 900, 3, (1,.74,.47)),
    ):
        area(name, tuple(v*factor for v in pos), energy*factor**2, size*factor, color, focus)
    camera_data = bpy.data.cameras.new("Product camera")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = max(width*1.85, height*2.35)
    camera = bpy.data.objects.new("Product camera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (6*factor,-8*factor,height*.55+4*factor)
    aim(camera, focus)
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 456
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pack", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--samples", type=int, default=16, choices=range(4, 65))
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    pack, out = args.pack.resolve(), args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    for slot in SLOTS:
        render(pack / f"iy_v3_fitted_{slot}.glb", out / f"{slot}.png", args.samples)


if __name__ == "__main__":
    main()
