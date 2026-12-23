#!/usr/bin/env python3
"""Static contract for per-arena lighting/atmosphere offsets."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")
def main():
    policy = read("src/shared/ArenaMoodPolicy.luau")
    assert "GetService" not in policy, "ArenaMoodPolicy must stay pure"
    for arena in ("YARD =", "SORTING =", "FOUNDRY =", "SKY =", "DOCK ="):
        assert arena in policy, f"ArenaMoodPolicy missing {arena}"
    assert "function Mood.get" in policy and "function Mood.apply" in policy
    lighting = read("src/client/EnvironmentLighting.client.luau")
    for needle in ('WaitForChild("ArenaMoodPolicy")',
                   "local mood = ArenaMoodPolicy.get(arena)",
                   "grade.Saturation = pipeline.saturation * mood.saturation",
                   "Lighting.ExposureCompensation = pipeline.exposure + mood.exposure",
                   "atmosphere.Density = pipeline.atmosphereDensity * mood.density",
                   "atmosphere.Haze = pipeline.atmosphereHaze + mood.haze"):
        assert needle in lighting, f"EnvironmentLighting missing {needle!r}"
    workflow = read(".github/workflows/rojo-build.yml")
    assert "./luau scripts/test_arena_mood_policy.luau" in workflow
    assert "python3 scripts/check_arena_mood_contract.py" in workflow
    print("IRON YARD arena mood contract: OK")
if __name__ == "__main__":
    main()
