#!/usr/bin/env python3
"""Original industrial FPS cover kit for IRON YARD, authored inside Blender.

Run in Blender or via Blender MCP execute_blender_code. Generates three cover
silhouettes, each in LOD0 and LOD1, and exports six GLBs via handoff_export.
Purely visual assets: Roblox gameplay collision must be authored separately.
"""
import argparse
import importlib.util
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("handoff_export", ROOT / "handoff_export.py")
handoff = importlib.util.module_from_spec(spec)
spec.loader.exec_module(handoff)

PALETTE = {
    "steel": ((0.18, 0.23, 0.27, 1), 0.72, 0.52),
    "dark": ((0.065, 0.075, 0.085, 1), 0.84, 0.28),
    "safety": ((0.83, 0.39, 0.07, 1), 0.55, 0.31),
    "concrete": ((0.39, 0.42, 0.42, 1), 0.95, 0.0),
    "edge": ((0.67, 0.68, 0.59, 1), 0.66, 0.2),
}

def material(name):
    key = "IRONYARD_" + name
    mat = bpy.data.materials.get(key) or bpy.data.materials.new(key)
    mat.diffuse_color, roughness, metallic = PALETTE[name]
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat

def cuboid(label, loc, size, mat, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    ob = bpy.context.object
    ob.name = "IRONYARD_" + label
    ob.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    ob.data.materials.append(material(mat))
    if bevel:
        modifier = ob.modifiers.new("Edge chamfer", "BEVEL")
        modifier.width = min(bevel, min(size) * .2)
        modifier.segments = 1
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return ob

def cover_barricade(lod):
    parts = [
        cuboid("Barricade_Core", (0,0,.72), (3.3,.62,1.44), "concrete", .05),
        cuboid("Barricade_Cap", (0,0,1.47), (3.45,.75,.16), "edge", .02),
    ]
    if lod == 0:
        for x in (-1.35,1.35):
            parts.append(cuboid("Barricade_SteelBrace", (x,-.34,.73), (.12,.1,1.25), "steel", .015))
        parts.append(cuboid("Barricade_SafetyStripe", (0,-.38,1.22), (2.65,.035,.10), "safety"))
    return parts

def cover_generator(lod):
    parts = [
        cuboid("Generator_Body", (0,0,.95), (2.7,1.4,1.9), "steel", .07),
        cuboid("Generator_Base", (0,0,.12), (2.95,1.55,.24), "dark", .025),
        cuboid("Generator_Top", (0,0,1.96), (2.85,1.53,.14), "dark", .015),
    ]
    if lod == 0:
        for x in (-.75,-.38,0,.38,.75):
            parts.append(cuboid("Generator_Vent", (x,-.716,1.05), (.12,.04,.8), "dark", .01))
        for x in (-1.1,1.1):
            parts.append(cuboid("Generator_LiftEye", (x,0,2.1), (.15,.45,.17), "safety", .015))
    return parts

def cover_container(lod):
    parts = [
        cuboid("Container_Shell", (0,0,1.45), (4.8,2.15,2.9), "safety", .045),
        cuboid("Container_Threshold", (0,-1.09,.15), (4.65,.11,.3), "dark"),
    ]
    if lod == 0:
        for x in (-2.05,-1.55,-1.05,-.55,0,.55,1.05,1.55,2.05):
            parts.append(cuboid("Container_Rib", (x,-1.088,1.5), (.08,.055,2.6), "steel", .012))
        for x in (-2.28,2.28):
            parts.append(cuboid("Container_Corner", (x,-1.11,1.48), (.15,.12,2.85), "dark", .02))
    return parts

BUILDERS = {"barricade": cover_barricade, "generator": cover_generator,
            "container": cover_container}

def build(out):
    out = Path(out).expanduser().resolve()
    if not out.is_dir():
        raise ValueError("Create output directory before running: " + str(out))
    if bpy.context.mode != "OBJECT":
        raise RuntimeError("Run cover-kit generation in Blender Object mode")
    # Fail before creating any mesh if even one export would overwrite an asset.
    expected = [
        out / ("iron_yard_cover_" + name + "_lod" + str(lod) + ext)
        for name in BUILDERS for lod in (0, 1)
        for ext in (".glb", ".handoff.json")
    ]
    existing = [str(path) for path in expected if path.exists()]
    if existing:
        raise FileExistsError("Refusing partial kit export; existing: " + ", ".join(existing))
    for name, builder in BUILDERS.items():
        for lod in (0,1):
            bpy.ops.object.select_all(action="DESELECT")
            # Avoid overwriting scene content; this kit is generated in a clean scene.
            parts = builder(lod)
            for part in parts:
                if not part.data.uv_layers:
                    raise RuntimeError("Missing UVs after bevel: " + part.name)
            bpy.ops.object.select_all(action="DESELECT")
            for part in parts:
                part.select_set(True)
            bpy.context.view_layer.objects.active = parts[0]
            bpy.context.scene["iron_yard_export_dir"] = str(out)
            bpy.context.scene["iron_yard_asset_slug"] = "iron_yard_cover_" + name + "_lod" + str(lod)
            print("Exported:", handoff.export_selected())
            bpy.ops.object.delete(use_global=False)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True)
    argv = __import__("sys").argv
    args = parser.parse_args(argv[argv.index("--")+1:] if "--" in argv else [])
    build(args.out)
