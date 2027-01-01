"""Generate four fitted industrial meshes, without modifying V2/V3 assets.

blender -b --factory-startup --python-use-system-env --python-exit-code 1 \
    --python tools/blender/generate_fitted_industrial_pack.py -- --output-dir /tmp/iy-fitted
"""
import argparse
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_industrial_fit import TARGETS, inspect
from generate_cover import cube, material
from generate_textured_pack_v3 import texture_material


def build(slot, width, depth, height):
    steel = material("Fitted painted steel", {
        "short": (.18, .24, .26), "medium": (.21, .29, .24),
        "tall": (.27, .16, .12), "crate": (.16, .20, .24)
    }[slot], .55, .55)
    alloy = material("Fitted galvanized trim", (.31, .36, .38), .73, .42)
    amber = material("Fitted caution paint", (.78, .35, .065), .23, .52)
    dark = material("Fitted panel seams", (.045, .052, .058), .35, .66)

    def c(name, x, y, z, w, d, h, m, bevel=0):
        obj = cube(name, (x, y, z), (w, d, h), m)
        if bevel:
            # Faceted bevels catch light without smoothing the flat panels.
            mod = obj.modifiers.new("Light-catching edges", "BEVEL")
            mod.width = bevel
            mod.segments = 1
            bpy.ops.object.modifier_apply(modifier=mod.name)

    if slot == "crate":
        c("Low cargo tub", 0, 0, height/2, width-.09, depth-.09, height-.06, steel, .024)
        for x in (-width/2+.065, width/2-.065):
            for y in (-depth/2+.065, depth/2-.065):
                c("Flush corner boot", x, y, height/2, .13, .13, height, alloy, .010)
        for side in (-1, 1):
            c("Lid seam", 0, side*(depth/2-.027), height-.085, width-.30, .028, .038, dark)
            for x in (-.34, .34):
                c("Lid latch", x, side*(depth/2-.018), height-.11, .13, .034, .09, amber)
            for x in (-width*.23, width*.23):
                c("Forklift pocket rim", x, side*(depth/2-.021), .079,
                  .24, .034, .084, alloy, .006)
                c("Forklift pocket recess", x, side*(depth/2-.009), .079,
                  .181, .016, .049, dark)
        return

    c("Weathered corrugated container body", 0, 0, height/2, width-.11, depth-.11, height-.10, steel, .018)
    for x in (-width/2+.075, width/2-.075):
        for y in (-depth/2+.075, depth/2-.075):
            c("Corner load post", x, y, height/2, .15, .15, height, alloy, .012)
    # Existing arena doors face ±Z in Roblox/glTF. Blender's Y becomes
    # glTF Z, so the doors sit at ±Y here, not on the ±X faces.
    count = {"short": 11, "medium": 13, "tall": 15}[slot]
    markers = {"short": 1, "medium": 2, "tall": 3}[slot]
    for side in (-1, 1):
        for z in (.092, height-.092):
            c("Side edge trim", side*(width/2-.026), 0, z, .052, depth-.28, .104, alloy)
        for i in range(count):
            y = -depth/2+.29+(depth-.58)*i/(count-1)
            c("Pressed rib", side*(width/2-.038), y, height/2, .058, .073, height-.30, steel)
        if slot == "tall":
            c("Raised upper frame", side*(width/2-.022), 0, height*.76, .043, depth-.31, .055, alloy)
        for i in range(markers):
            y = (i-(markers-1)/2)*.30
            c("Side identification stripe", side*(width/2-.008), y, .24,
              .016, .17, .13, amber, .004)

    for face in (-1, 1):
        c("Dark gasket between doors", 0, face*(depth/2-.044), height/2,
          .028, .029, height-.37, dark)
        for door in (-1, 1):
            x = door*(width-.24)/4
            c("Recessed framed door", x, face*(depth/2-.046), height/2,
              (width-.25)/2-.025, .032, height-.32, steel, .006)
            for i in range(markers):
                mark_x = x + door*.24 + (i-(markers-1)/2)*.13
                c("High-contrast door identification", mark_x,
                  face*(depth/2-.018), height-.40, .068, .026, .18, amber, .005)
            c("Vertical locking rail", x, face*(depth/2-.024), height/2,
              .061, .029, height-.38, alloy)
            for z in (.22, height-.22):
                c("Door hinge plates", x+door*(width-.66)/4, face*(depth/2-.017), z,
                  .133, .028, .092, alloy, .006)
            c("Recessed latch handle", x+.065, face*(depth/2-.012), height*.43,
              .16, .023, .051, amber)



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=False)
    rows = {}
    for slot, target in TARGETS.items():
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        # 6 studs per Blender unit; model details are built to the intended
        # footprint, rather than stretched after export.
        w, h, d = (v/6 for v in target)
        build(slot, w, d, h)
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        mats = {m for obj in meshes for m in obj.data.materials}
        for mat in sorted(mats, key=lambda mat: mat.name):
            texture_material(mat)
        triangles = sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
        if not 0 < triangles <= 5000:
            raise ValueError(f"{slot}: triangle budget exceeded")
        bpy.ops.object.select_all(action="DESELECT")
        for obj in meshes:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
        # Bake the origin to the center of the footprint at floor level.
        bpy.context.scene.cursor.location = Vector((0, 0, 0))
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        path = out / f"iy_v3_fitted_{slot}.glb"
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                                  use_selection=True, export_apply=True, export_yup=True)
        row = inspect(path, target)
        if not row["passes"]:
            raise ValueError(f"{slot}: fit check failed: {row}")
        rows[slot] = dict(row, triangles=triangles, status="generated_not_uploaded")
    (out/"fit-catalog.json").write_text(json.dumps(rows, indent=2)+"\n", encoding="utf-8")


if __name__ == "__main__":
    main()
