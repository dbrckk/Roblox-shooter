# Industrial cover kit — Blender MCP

Generate six original GLBs: **concrete barricade**, **industrial generator**, **freight container**, each in LOD0 and LOD1. The kit is authored in `tools/blender_mcp/build_cover_kit.py` and uses the existing guarded `handoff_export.py`.

## Generation

Run Blender in background with `blender --background --python tools/blender_mcp/build_cover_kit.py -- --out /absolute/existing/output/directory`, or call `build("/absolute/existing/output/directory")` through Blender MCP after loading the script in Blender's Python context. Use an empty Blender scene. Six GLBs and six JSON handoff manifests are produced; exports refuse overwrites. Source geometry remains reproducible.

## Gameplay contract

These assets are **visual only**. Never use the decorative GLB meshes as authoritative hit detection or collision. Roblox server-authored collision primitives must match silhouette and allow fair line-of-sight. Review cover height for crouching, jumping and camera peek; keep sniper sightlines, safe spawns and bot navigation intact. LOD1 intentionally omits vents, braces and corrugations while preserving primary silhouette. Select LOD based on distance and device budget, not competitive advantage.

## Acceptance

Inspect normals/UVs and actual GLB PBR material payloads. Validate material look in Roblox Studio; generated materials are scalar Principled BSDF values, **not baked normal/roughness/metallic texture maps**. Add full authored PBR textures and Roblox-approved asset IDs before production activation. Measure Android frame time, collision fidelity and visibility on all five arenas. This commit does not perform an upload or publication.
