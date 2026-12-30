#!/usr/bin/env python3
"""Blender MCP handoff: export selected, original IRON YARD meshes to GLB.

Run inside Blender's Python environment (including through Blender MCP's
execute_blender_code). This script does not upload, publish, or change Roblox.
Set scene custom properties iron_yard_export_dir and iron_yard_asset_slug,
select only approved mesh objects, then execute this file.
"""
import json
import re
from pathlib import Path
import bpy

PREFIX = "IRONYARD_"
MAX_TRIANGLES = 120000
MAX_MESHES = 48


def export_selected():
    scene = bpy.context.scene
    target = str(scene.get("iron_yard_export_dir", "")).strip()
    slug = str(scene.get("iron_yard_asset_slug", "")).strip()
    if not target or not re.fullmatch(r"[a-z][a-z0-9_]{2,63}", slug):
        raise ValueError("Set iron_yard_export_dir and safe iron_yard_asset_slug on scene")
    out = Path(target).expanduser().resolve()
    if not out.is_dir():
        raise ValueError("Export directory must already exist: " + str(out))
    selected = list(bpy.context.selected_objects)
    if not 1 <= len(selected) <= MAX_MESHES or any(o.type != "MESH" for o in selected):
        raise ValueError("Select 1-48 mesh objects only; no cameras, lights or empties")
    if len({o.name for o in selected}) != len(selected):
        raise ValueError("Duplicate mesh names")
    if any(not o.name.startswith(PREFIX) for o in selected):
        raise ValueError("Every exported mesh name must begin IRONYARD_")
    details = []
    total = 0
    for obj in selected:
        mesh = obj.data
        if not mesh.uv_layers:
            raise ValueError("Missing UVs: " + obj.name)
        if not mesh.materials or any(mat is None for mat in mesh.materials):
            raise ValueError("Missing material: " + obj.name)
        if any(abs(s) < 1e-6 for s in obj.scale):
            raise ValueError("Degenerate object scale: " + obj.name)
        if any(not face.use_smooth and len(face.vertices) < 3 for face in mesh.polygons):
            raise ValueError("Invalid polygon: " + obj.name)
        tris = sum(max(0, len(face.vertices) - 2) for face in mesh.polygons)
        total += tris
        details.append({"name": obj.name, "triangles": tris, "uv_layers": len(mesh.uv_layers)})
    if total == 0 or total > MAX_TRIANGLES:
        raise ValueError("Triangle budget exceeded or empty geometry: " + str(total))
    glb = out / (slug + ".glb")
    manifest = out / (slug + ".handoff.json")
    if glb.exists() or manifest.exists():
        raise FileExistsError("Refusing to overwrite an existing export")
    bpy.ops.export_scene.gltf(
        filepath=str(glb), export_format="GLB", use_selection=True,
        export_apply=True, export_materials="EXPORT",
    )
    if not glb.is_file() or glb.stat().st_size < 32:
        raise RuntimeError("GLB export failed")
    # Handoff is a local QA record, not proof of Roblox moderation or PBR activation.
    data = {"schema": 1, "slug": slug, "glb": glb.name,
            "triangles": total, "meshes": details,
            "status": "local_export_only",
            "requires": ["existing GLB validator", "Roblox asset approval",
                         "owner-authorized Open Cloud upload", "in-engine Android QA"]}
    manifest.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    return str(glb)


if __name__ == "__main__":
    print(export_selected())
