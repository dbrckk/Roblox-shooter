#!/usr/bin/env python3
"""Static contract for the local footstep/slide/landing dust layer.

Cosmetic only: it must stay a client-local pooled Part effect with bounded
budgets, no physics/query/touch, no raycast, no network and no gameplay read.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def without_comments(source):
    lines = []
    for line in source.splitlines():
        stripped = line.lstrip()
        if stripped.startswith("--"):
            continue
        lines.append(line)
    return "\n".join(lines)


def main():
    policy = read("src/shared/FootstepDustPolicy.luau")
    dust = read("src/client/FootstepDust.luau")
    dust_code = without_comments(dust)
    audio = read("src/client/MovementAudio.luau")
    client = read("src/client/init.client.luau")
    workflow = read(".github/workflows/rojo-build.yml")

    # The policy stays pure and bounded.
    for forbidden in ("GetService", "Instance.new", "Raycast", "Workspace"):
        assert forbidden not in policy, f"FootstepDustPolicy must stay pure: {forbidden}"
    assert "Policy.MAX_PUFFS = 8" in policy
    for bucket in ('["ECO|false"] = 0', '["ECO|true"] = 0',
                   '["BALANCED|false"] = 4', '["BALANCED|true"] = 2',
                   '["QUALITY|false"] = 6', '["QUALITY|true"] = 3'):
        assert bucket in policy, f"missing dust budget {bucket}"
    for kind in ("STEP =", "LANDING =", "SLIDE ="):
        assert kind in policy, f"missing dust kind {kind}"
    assert "STONE =" in policy and "EARTH =" in policy
    for clean in ("METAL =", "WOOD =", "GLASS =", "POLYMER =", "SOFT ="):
        assert clean not in policy, f"dust must not be defined on {clean}"
    assert "function Policy.budget" in policy
    assert "function Policy.puff" in policy
    assert "function Policy.slot" in policy
    assert "math.clamp(surface.opacity * opacityScale, Policy.OPACITY_MIN, Policy.OPACITY_MAX)" in policy

    # Client layer: pooled, non physical, no new loop, no network.
    assert 'WaitForChild("FootstepDustPolicy")' in dust
    assert 'WaitForChild("CombatVfxProfile")' in dust
    assert 'SurfaceProfile.surfaceKind(floorName)' in dust
    for forbidden in ("Raycast", ":FireServer", "FireAllClients", "TweenService",
                      "Debris", "PointLight", "Touched", "RenderStepped",
                      "Heartbeat", "BindToRenderStep", "task.wait", "task.spawn"):
        assert forbidden not in dust_code, f"FootstepDust must not use {forbidden}"
    for property_guard in ("part.Anchored = true", "part.CanCollide = false",
                           "part.CanQuery = false", "part.CanTouch = false",
                           "part.CastShadow = false"):
        assert property_guard in dust, f"missing part guard {property_guard!r}"
    # ECO must not allocate a single Part.
    budget_guard = dust.index("if budget <= 0 then return end")
    first_alloc = dust.index("local record = ensurePart(index)")
    assert budget_guard < first_alloc, "ECO budget must be checked before creating a Part"
    assert "Policy.slot(active, budget)" in dust
    assert "if activeCount <= 0 then return end" in dust, "idle frames must return immediately"
    assert "if Policy.budget(currentPreset(), touch) <= 0 then" in dust, \
        "switching to ECO must drop live dust"
    assert "Instance.new(\"Part\")" in dust
    assert "Instance.new(\"MeshPart\")" not in dust

    # MovementAudio owns the cadence; the dust never duplicates stride logic.
    assert "self.contactListener" in audio
    assert "function MovementAudio:_contact(kind, materialName, root, humanoid, strength)" in audio
    for kind in ('"STEP"', '"LANDING"', '"SLIDE"'):
        assert f'_contact({kind}, floor.Name, root, humanoid' in audio, \
            f"MovementAudio must publish the {kind} contact"
    assert "self:_updateSlide(floor, speed, slideRemaining, dt, root, humanoid)" in audio

    # init.client wires the listener and advances the pool from the existing
    # camera-feel step, without adding a loop.
    assert 'require(script:WaitForChild("FootstepDust"))' in client
    assert "movementAudio.contactListener = FootstepDust.emit" in client
    assert "FootstepDust.step(now)" in client
    assert client.index("movementAudio:update(") < client.index("FootstepDust.step(now)")

    assert "./luau scripts/test_footstep_dust_policy.luau" in workflow
    assert "python3 scripts/check_footstep_dust_contract.py" in workflow
    print("IRON YARD footstep dust contract: budgets, surfaces, pool and wiring OK")


if __name__ == "__main__":
    main()
