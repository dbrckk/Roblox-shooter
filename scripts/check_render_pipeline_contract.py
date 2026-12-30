#!/usr/bin/env python3
"""Static checks for the IRON YARD render pipeline."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(p): return (ROOT / p).read_text(encoding="utf-8")
def has(src, items, scope):
    for item in items:
        if item not in src: raise AssertionError(f"{scope} is missing {item!r}")
def main():
    project = json.loads(read("default.project.json"))
    props = project["tree"]["Lighting"]["$properties"]
    assert props.get("Technology") == "Future", "Lighting.Technology must be Future"
    policy = read("src/shared/RenderPipelinePolicy.luau")
    if "GetService" in policy: raise AssertionError("RenderPipelinePolicy must stay pure")
    has(policy, ("Policy.SKY_FACES", "function Policy.get(", "function Policy.skybox("), "RenderPipelinePolicy")
    lighting = read("src/client/EnvironmentLighting.client.luau")
    has(lighting, ('RenderPipeline.get(', "pipeline.bloomEnabled",
                   "pipeline.environmentSpecular", "pipeline.shadowSoftness",
                   'getOrCreate("IronYardSunRays", "SunRaysEffect")'), "EnvironmentLighting")
    art = read("src/server/ArenaArt.luau")
    has(art, ("IronYardSky", "sky.SkyboxBk", "EnvironmentDiffuseScale", "EnvironmentSpecularScale"), "ArenaArt")
    contact = read("src/client/ContactShadow.client.luau")
    has(contact, ("ContactShadowPolicy", "CanCollide = false", "CanQuery = false", "CanTouch = false",
                  "CastShadow = false", "script.Destroying:Connect", "Workspace:Raycast"), "ContactShadow")
    shadow_policy = read("src/shared/ContactShadowPolicy.luau")
    has(shadow_policy, ("MAX_BLOBS = 8", "function Policy.budget", "function Policy.shouldUpdate"), "ContactShadowPolicy")
    has(shadow_policy, ("function Policy.order(", "entry.distance = dx * dx + dy * dy + dz * dz",
                        "return a.order < b.order"), "ContactShadowPolicy ordering")
    has(contact, ("Policy.order(list, eye.X, eye.Y, eye.Z)",
                  "local eye = camera and camera.CFrame.Position",
                  "table.clear(seen)", "table.remove(spare) or {}",
                  "list[count] = entry", "filterList[1] = entry.model",
                  "spare[#spare + 1] = list[i]"), "ContactShadow allocations")
    if contact.count("Workspace.CurrentCamera") != 1:
        raise AssertionError("contact shadow camera must be read once per refresh")
    for forbidden in ("table.sort", "table.insert", "{ model = model", "Math.random"):
        if forbidden in contact:
            raise AssertionError("contact shadow refresh allocates per tick: " + forbidden)
    pbr_policy = read("src/shared/WorldPbrPolicy.luau")
    has(pbr_policy, ("yard_concrete", "painted_metal", "timber_crate", "function Policy.mapsReady"), "WorldPbrPolicy")
    has(read("src/server/MapService.luau"), ('WorldPbr.apply(spawn, "yard_concrete")',), "MapService")
    has(read("src/server/IndustrialProps.luau"),
        ('WorldPbr.apply(lowerPallet, "timber_crate")', 'WorldPbr.apply(upright, "painted_metal")'), "IndustrialProps")
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, ("./luau scripts/test_render_pipeline_policy.luau",
                   "./luau scripts/test_contact_shadow_policy.luau",
                   "python3 scripts/check_render_pipeline_contract.py"), "CI workflow")
    print("IRON YARD render pipeline contract: OK")
if __name__ == "__main__":
    main()
