# IRON YARD — Blender asset pipeline (issue #325)

## Pilot asset
`tools/blender/generate_cover.py` creates an original modular industrial cover (3m wide) with painted metal, worn edges, recessed panels and safety accents. It exports a GLB and a JSON manifest with SHA-256, triangle count, material names, collision proxy and an explicit `generated_not_uploaded` state.

## Reproduce
On a machine with Blender installed:

```bash
mkdir -p /tmp/iron-yard-assets
blender -b --factory-startup --python tools/blender/generate_cover.py -- --output-dir /tmp/iron-yard-assets
sha256sum /tmp/iron-yard-assets/iy_industrial_cover_a.glb
cat /tmp/iron-yard-assets/iy_industrial_cover_a.manifest.json
```

The exporter does **not** upload to Roblox, change live game assets, execute arbitrary issue content, or access credentials. The GLB is a build artifact and should not be committed blindly. Geometry is reproducible; GLB bytes may vary with Blender exporter versions.

## Integration gates
1. Inspect geometry in Blender and Roblox Studio: origin, scaling, normals, collision, cover height and sightlines.
2. Check Roblox mesh import requirements and supported Open Cloud asset types before implementing upload. Do not assume GLB is accepted by an API endpoint.
3. Convert material appearance to Roblox-compatible textures/materials and inspect on Android hardware.
4. Import to the correct account/group, capture the real asset ID, update the existing asset registry without overwriting IDs.
5. Wire asset into the Rojo world only after the registry and collision checks pass.
6. Build CI; publish to the existing public experience only through the repository's explicit release authorization.

## Security and operations
Keep the existing `iron-yard-control` allowlist. Do not let issue bodies supply shell commands, paths or environment variables. A future asset worker should consume validated, versioned manifests from an approved branch; run with restricted filesystem access and time/memory limits; write job IDs and idempotent status files; avoid leaking tokens in logs. The duplicate health results observed on issue #324 warrant an idempotency audit before enabling unattended writes.

## Acceptance
A GLB and matching manifest generated locally, visible geometry in Roblox Studio, a verified import path, mobile visual/performance evidence, and a reviewed PR are required before calling this production-ready.
