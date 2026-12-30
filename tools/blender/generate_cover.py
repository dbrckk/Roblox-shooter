#!/usr/bin/env python3
"""Generate a deterministic, original modular industrial cover asset.

Run: blender -b --factory-startup --python tools/blender/generate_cover.py -- --output-dir /tmp/iron-yard-assets
No network, secrets, or Roblox publication. Issue #325.
"""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import sys

import bpy

def material(name, color, metallic, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    node = mat.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = (*color, 1)
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = roughness
    return mat

def cube(name, location, scale, mat, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Edge highlights", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        mod = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output-dir", required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    out = Path(args.output_dir).resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    steel = material("IY_PaintedSteel_Charcoal", (.105, .135, .16), .72, .38)
    edge = material("IY_WornSteel", (.36, .39, .40), .82, .42)
    accent = material("IY_SafetyOrange", (.88, .22, .035), .42, .43)
    dark = material("IY_RecessedPanels", (.035, .045, .052), .5, .57)
    # 3m wide x 1.15m tall x .65m deep, origin at floor center.
    cube("Body", (0, 0, .575), (3, .65, 1.15), steel, .045)
    for x in (-1.38, 1.38):
        cube("Corner reinforcement", (x, -.337, .575), (.13, .055, 1.03), edge, .014)
    for z in (.19, .96):
        cube("Horizontal bracing", (0, -.346, z), (2.65, .05, .075), edge, .012)
    for x in (-.87, 0, .87):
        cube("Recessed panel", (x, -.348, .575), (.71, .028, .62), dark, .018)
        cube("Safety accent", (x, -.368, .36), (.55, .012, .045), accent, .005)
    for x in (-1.16, 1.16):
        cube("Top lifting socket", (x, 0, 1.17), (.24, .38, .12), edge, .018)
    # Export meshes only, no cameras or lights.
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    glb = out / "iy_industrial_cover_a.glb"
    bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    digest = hashlib.sha256(glb.read_bytes()).hexdigest()
    tris = sum(len(poly.vertices) - 2 for obj in meshes for poly in obj.data.polygons)
    manifest = {
        "schema_version": 1,
        "asset_name": "iy_industrial_cover_a",
        "category": "arena_cover",
        "source": "tools/blender/generate_cover.py",
        "file": glb.name,
        "sha256": digest,
        "size_bytes": glb.stat().st_size,
        "triangles": tris,
        "dimensions_m": [3.0, .65, 1.29],
        "pivot": "floor_center",
        "collision": "box_3.0x0.65x1.29",
        "materials": [m.name for m in (steel, edge, accent, dark)],
        "license": "original_project_asset",
        "roblox_asset_id": None,
        "status": "generated_not_uploaded",
    }
    (out / "iy_industrial_cover_a.manifest.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    print("IRON_YARD_ASSET_RESULT=" + json.dumps(manifest, sort_keys=True))

if __name__ == "__main__":
    main()
