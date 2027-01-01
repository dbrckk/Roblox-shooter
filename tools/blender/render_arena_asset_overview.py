"""Blender review of actual GLBs on the arena's container/pallet footprint.

blender -b --factory-startup --threads 4 --python-exit-code 1 \
    --python tools/blender/render_arena_asset_overview.py -- \
    --fitted FITTED --pallets PALLETS --out OVERVIEW.png
This is deliberately not a reconstruction of buildings or a Studio capture.
"""
import argparse
from pathlib import Path
import re
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render_fitted_review import aim, area

SCALE = 6
MAP = Path(__file__).resolve().parents[2] / "src/server/MapService.luau"
PALLETS = ("crate", "wrapped_freight", "steel_cage", "crate", "wrapped_freight")


def placements():
    source = MAP.read_text(encoding="utf-8")
    grid = ("for row = -1, 1 do", "for column = -1, 1 do",
            "if not (row == 0 and column == 0) then",
            "local x, z = column * 100, row * 103",
            "local height = 15 + ((row + column + 6) % 3) * 6")
    if not all(line in source for line in grid):
        raise ValueError("Arena grid changed; review the offline layout")
    for row in (-1, 0, 1):
        for col in (-1, 0, 1):
            if (row, col) != (0, 0):
                yield ("short", "medium", "tall")[(row + col + 6) % 3], col*100, row*103
    block = re.search(r'for i, point in ipairs\(\{(.*?)\}\) do\s+local crate = part\(folder, "INDUSTRIAL / pallet stack "', source, re.S)
    if not block:
        raise ValueError("Pallet block not found in MapService")
    positions = re.findall(r"Vector2\.new\((-?\d+),\s*(-?\d+)\)", block.group(1))
    if len(positions) != len(PALLETS):
        raise ValueError("Pallet count changed; review the local style assignment")
    for slot, (x, z) in zip(PALLETS, positions):
        yield slot, int(x), int(z)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fitted", type=Path, required=True)
    parser.add_argument("--pallets", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    positions = list(placements())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    templates = {}
    for slot, x, z in positions:
        if slot not in templates:
            directory = args.pallets if slot in ("wrapped_freight", "steel_cage") else args.fitted
            glb = directory / f"iy_v3_fitted_{slot}.glb"
            before = set(bpy.context.scene.objects)
            bpy.ops.import_scene.gltf(filepath=str(glb.resolve()))
            created = set(bpy.context.scene.objects) - before
            if len(created) != 1:
                raise ValueError(f"{glb.name}: expected a single grounded mesh root")
            (root,) = created
            if root.type != "MESH" or max(abs(v) for v in root.location) > 0.0001:
                raise ValueError(f"{glb.name}: unexpected mesh type or origin")
            templates[slot] = root
            root.hide_render = True
        clone = templates[slot].copy()
        bpy.context.collection.objects.link(clone)
        clone.hide_render = False
        # Roblox X/Z -> Blender X/-Y. The imported GLBs already use a floor origin.
        clone.location = (x / SCALE, -z / SCALE, 0)
    assert len(positions) == 13 and len(templates) == 6
    bpy.ops.mesh.primitive_plane_add(size=356/SCALE, location=(0, 0, -.015))
    floor = bpy.data.materials.new("Review ground")
    floor.use_nodes = True
    pbr = floor.node_tree.nodes.get("Principled BSDF")
    pbr.inputs["Base Color"].default_value = (.20, .22, .24, 1)
    pbr.inputs["Roughness"].default_value = .83
    bpy.context.object.data.materials.append(floor)
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Arena ambience")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.47,.52,.62,1)
    world.node_tree.nodes["Background"].inputs[1].default_value = .47
    scene.world = world
    area("Large key", (-20,-25,54), 24000, 32, (1,.87,.71), (0,0,0))
    area("Cool fill", (19,17,34), 10000, 26, (.71,.82,1), (0,0,0))
    camera_data = bpy.data.cameras.new("Arena review")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 72
    camera = bpy.data.objects.new("Arena review", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (23,-29,72)
    aim(camera, (0,0,0))
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1120
    scene.render.resolution_y = 1030
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(args.out.resolve())
    bpy.ops.render.render(write_still=True)
    print(f"Reviewed {len(positions)} placements from {len(templates)} GLB templates")


if __name__ == "__main__":
    main()
