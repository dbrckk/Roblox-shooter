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

PALLET_VARIANTS = dict.fromkeys(('wrapped_freight', 'steel_cage'), TARGETS['crate'])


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



def build_pallet_variant(slot, width, depth, height):
    timber = material("Dark pallet runners", (.21,.12,.064), .05,.79)
    if slot == "wrapped_freight":
        skin = material("Weathered cream freight wrap", (.59,.57,.45), .06,.57)
        trim = material("Gray woven cargo straps", (.11,.13,.14), .06,.76)
        frame = material("Freight wrap corners", (.42,.41,.35), .13,.59)
        marker = material("Wrapped freight safety tag", (.81,.31,.045), .09,.55)
    else:
        skin = material("Olive industrial panels", (.18,.26,.16), .46,.60)
        trim = material("Steel cage angle iron", (.32,.38,.38), .65,.44)
        frame = material("Dark steel cage interior", (.048,.075,.062), .39,.62)
        marker = material("Steel cage safety tag", (.87,.39,.082), .22,.55)

    def c(name, pos, size, mat, bevel=0):
        obj = cube(name, pos, size, mat)
        if bevel:
            mod = obj.modifiers.new("Light-catching edges", "BEVEL")
            mod.width = bevel
            mod.segments = 1
            bpy.ops.object.modifier_apply(modifier=mod.name)

    for x in (-width*.36, 0, width*.36):
        c("Pallet foot", (x,0,.035), (.16,depth-.08,.07), timber, .007)
    c("Load deck", (0,0,.093), (width-.03,depth-.03,.055), timber, .009)
    for x in (-width/2+.065, width/2-.065):
        for y in (-depth/2+.065, depth/2-.065):
            c("Protective corner", (x,y,(height+.075)/2), (.13,.13,height-.075), frame, .009)

    if slot == "wrapped_freight":
        c("Wrapped load", (0,0,(height+.12)/2), (width-.13,depth-.13,height-.12), skin, .037)
        for z in (.22,.34):
            for face in (-1,1):
                c("Overlap in wrap", (0,face*(depth/2-.061),z),
                  (width-.18,.015,.022), frame)
        for x in (-.32,.32):
            c("Strap over top", (x,0,height-.014), (.09,depth-.08,.025), trim)
            for face in (-1,1):
                c("Vertical strap", (x,face*(depth/2-.046),height*.57),
                  (.09,.024,height*.77), trim)
        for face in (-1,1):
            c("Sealed freight corner tab", (.43,face*(depth/2-.017),.27),
              (.17,.022,.09), marker, .006)
    else:
        c("Recessed cage liner", (0,0,(height+.12)/2), (width-.18,depth-.18,height-.12), frame, .022)
        for face in (-1,1):
            c("Olive kick plate", (0,face*(depth/2-.04),.204),
              (width-.17,.057,.16), skin, .009)
            for x in (-.49,-.245,0,.245,.49):
                c("Front cage bar", (x,face*(depth/2-.03),height*.59),
                  (.035,.045,height*.70), trim)
            for y in (-.46,-.23,0,.23,.46):
                c("Side cage bar", (face*(width/2-.03),y,height*.59),
                  (.045,.035,height*.70), trim)
            c("Side cage cap", (face*(width/2-.035),0,height-.041),
              (.068,depth-.13,.055), trim, .008)
            c("Front cage cap", (0,face*(depth/2-.035),height-.041),
              (width-.13,.068,.055), trim, .008)
            c("Equipment tag", (.37,face*(depth/2-.009),.214),
              (.24,.017,.089), marker, .005)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--pallet-variants", action="store_true",
                        help="Export the wrapped freight and steel cage separately")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=False)
    rows = {}
    targets = PALLET_VARIANTS if args.pallet_variants else TARGETS
    for slot, target in targets.items():
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        # 6 studs per Blender unit; model details are built to the intended
        # footprint, rather than stretched after export.
        w, h, d = (v/6 for v in target)
        if args.pallet_variants:
            build_pallet_variant(slot, w, d, h)
        else:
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
    catalog = "pallet-catalog.json" if args.pallet_variants else "fit-catalog.json"
    (out/catalog).write_text(json.dumps(rows, indent=2)+"\n", encoding="utf-8")


if __name__ == "__main__":
    main()
