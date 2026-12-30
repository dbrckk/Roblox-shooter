# Blender MCP → IRON YARD: production handoff

This is the **Roblox shooter** project, not Chaos Survival. Blender MCP is the authoring interface; Roblox Open Cloud is the owner-authorized asset delivery interface.

## Architecture
Blender MCP scene edits → `tools/blender_mcp/handoff_export.py` → local GLB + JSON handoff → existing `tools/weaponforge/validate_weapon_exports.py` or `tools/assetforge/validate_exports.py` (when matching their expected bundle) → owner-approved Open Cloud workflows → registry and loader → public release workflow after validation.

## Use from Blender MCP
1. Author **original** mesh geometry with correct pivots, UVs, named parts and PBR materials. Keep separate movable weapon parts (slide, bolt, magazine, pump) and the existing runtime contract.
2. Select only exportable mesh objects. Every name must start with `IRONYARD_`; no lights, cameras or helper empties.
3. Set Blender scene custom properties: `iron_yard_export_dir` to an **existing local directory** and `iron_yard_asset_slug` to a lowercase snake-case name (e.g. `ar24_receiver_lod0`).
4. In Blender MCP's Python execution, run:
   ```python
   exec(compile(open("tools/blender_mcp/handoff_export.py", encoding="utf-8").read(), "handoff_export.py", "exec"), {"__name__": "__main__"})
   ```
   The repository must be mounted at the working directory or use an absolute path.
5. Inspect the exported GLB and its `.handoff.json`. The handoff checks mesh-only selection, unique names, UVs, materials, nonzero scale and a conservative triangle ceiling; it **does not** certify PBR texture maps, Roblox permissions, alignment, animation or device FPS.
6. For production weapons, prefer the existing **ten-file LOD0/LOD1 forge contract** and its binary GLB validator. Do not upload a one-off handoff GLB as a production weapon without satisfying the existing names, LODs, textures, manifest and loader requirements.
7. Asset upload requires the repository's existing explicit owner authorization, moderation checks and creator IDs. Never expose Open Cloud keys through Blender MCP. No automatic Roblox publishing.

## Acceptance gates
- Verify silhouette, scale, pivots, orientation and mechanical parts against `docs/WEAPON_MESHES.md`.
- Inspect all color/normal/roughness/metallic maps, UVs and LODs.
- Confirm the asset is accepted by Roblox under the destination creator and the loader resolves it.
- Inspect actual Android and PC rendering, frame pacing, recoil and reload.
- Keep server hit validation and gameplay rules independent from mesh presentation.

No Blender MCP session, live asset upload or Roblox Studio/Android validation was performed by adding this integration.
