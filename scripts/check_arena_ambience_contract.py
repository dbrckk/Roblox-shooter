#!/usr/bin/env python3
"""Static contract for the per-arena ambient particle lot (cosmetic only)."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def has(src, items, scope):
    for item in items:
        if item not in src:
            raise AssertionError(f"{scope} is missing {item!r}")


def main():
    policy = read("src/shared/ArenaAmbiencePolicy.luau")
    assert "GetService" not in policy and "require(" not in policy, \
        "ArenaAmbiencePolicy must stay pure"
    has(policy, (
        "Policy.MAX_PARTS = 10",
        "function Policy.profile(", "function Policy.budget(", "function Policy.interval(",
        "function Policy.claim(", "function Policy.retireAll(", "function Policy.sample(",
        "function Policy.fade(", "function Policy.spawnOffset(", "function Policy.driftDirection(",
        'YARD = { kind = "DUST"', 'SORTING = { kind = "DUST"',
        'FOUNDRY = { kind = "EMBER"', 'SKY = { kind = "MIST"', 'DOCK = { kind = "MIST"',
    ), "ArenaAmbiencePolicy")

    client = read("src/client/ArenaAmbience.client.luau")
    has(client, (
        'WaitForChild("ArenaAmbiencePolicy")',
        'Policy.profile(Workspace:GetAttribute("IronYardDuelArena"))',
        'Policy.budget(player:GetAttribute("IronYardGraphicsPreset"), touch)',
        'Policy.interval(player:GetAttribute("IronYardGraphicsPreset"), touch)',
        "Policy.claim(slots, now, cap)",
        "Policy.sample(slot, now, index <= cap)",
        "Policy.fade(progress)",
        "Policy.spawnOffset(spawnIndex)",
        "Policy.driftDirection(spawnIndex)",
        "Policy.retireAll(slots)",
        "slot.part = mote",
        'mote.Name = "IronYardAmbientMote"',
        "mote.CanCollide = false", "mote.CanQuery = false",
        "mote.CanTouch = false", "mote.CastShadow = false",
        "mote.Anchored = true",
        # The 30 Hz updater exists only while at least one mote is alive.
        "local function stopLoop()",
        "local function ensureLoop()",
        "animationConnection = RunService.RenderStepped:Connect(step)",
        "animationConnection:Disconnect()",
        "if not alive then stopLoop() end",
        "nextStepAt = now + 1 / 30",
        "if slot and slot.part and slot.part.Parent then slot.part.Parent = nil end",
        # Emission follows the preset cadence, never a per-frame poll.
        "while script.Parent do",
        "task.wait(interval)",
        "task.wait(0.5)",
        "script.Destroying:Connect(function()",
        'Workspace:GetAttributeChangedSignal("IronYardDuelArena")',
        'player:GetAttributeChangedSignal("IronYardGraphicsPreset")',
    ), "ArenaAmbience client")
    for forbidden in ("TweenService", "Debris:AddItem", "Raycast(", "RemoteEvent", "RemoteFunction",
                      "PointLight", "SpotLight", "SurfaceLight", "ParticleEmitter"):
        if forbidden in client:
            raise AssertionError("ambient motes must not use " + forbidden)
    if "CanCollide = true" in client or "CanQuery = true" in client:
        raise AssertionError("ambient motes must stay non-physical")
    # Random allocations are avoided on purpose: deterministic offsets only.
    if "Random.new" in client or "math.random" in client:
        raise AssertionError("ambient motes must keep deterministic offsets")

    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, (
        "./luau scripts/test_arena_ambience_policy.luau",
        "python3 scripts/check_arena_ambience_contract.py",
    ), "CI workflow")
    parity = read("scripts/check_parity_contract.py")
    has(parity, ("./luau scripts/test_arena_ambience_policy.luau",), "parity contract")
    print("IRON YARD arena ambience contract: OK")


if __name__ == "__main__":
    main()
