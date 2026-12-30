#!/usr/bin/env python3
"""Static contract for the shooting-feel and per-shot budget lot.

Checks are structural: they prove the bounded input buffer is wired into the
real client fire path, per-weapon tracer styles stay pooled, and the hot
raycast helpers reuse persistent RaycastParams instead of allocating per
shot or per frame. No FPS gain is claimed without an in-engine measurement.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def has(source, needle, message):
    if needle not in source:
        raise AssertionError(message + ": missing " + repr(needle))


def main():
    policy = read("src/shared/ShotBufferPolicy.luau")
    for forbidden in ("GetService", "Instance.new", "Workspace", "Raycast",
                      "task.", "os.clock", "FireServer", "FireAllClients"):
        if forbidden in policy:
            raise AssertionError("ShotBufferPolicy must stay pure: " + forbidden)
    for needle in ("Policy.WINDOW = 0.18", "Policy.GRACE = 0.08",
                   "function Policy.new()", "function Policy.arm(state, weaponId, weapon, now, readyAt)",
                   "function Policy.claim(state, weaponId, token, now)",
                   "function Policy.cancel(state)",
                   "if weapon.automatic == true then return false end",
                   "readyAt - now > Policy.WINDOW",
                   "state.expiresAt = readyAt + Policy.GRACE"):
        has(policy, needle, "ShotBufferPolicy bounded contract")

    client = read("src/client/init.client.luau")
    has(client, 'local ShotBufferPolicy = require(shared:WaitForChild("ShotBufferPolicy"))',
        "client requires the shot buffer policy")
    has(client, "local pendingShot = ShotBufferPolicy.new()",
        "client owns a single pending shot slot")
    has(client, "local bufferedShotCall = false",
        "buffered wake cannot re-arm recursively")
    for needle in ("ShotBufferPolicy.arm(pendingShot, weaponId, config, now, readyAt)",
                   "ShotBufferPolicy.claim(pendingShot, weaponId, token, os.clock())",
                   "task.delay(waitSeconds + 0.004, function()",
                   "ShotBufferPolicy.cancel(pendingShot)"):
        has(client, needle, "client shot buffer wiring")
    if client.count("ShotBufferPolicy.cancel(pendingShot)") < 5:
        raise AssertionError("shot buffer must clear on swap, reload, menu, phase and death")
    equip = client.split("local function equipWeapon(", 1)[1].split(
        "local function syncDrillWeapon()", 1)[0]
    reload_body = client.split("local function requestReload()", 1)[1].split(
        "local function fireWeapon(", 1)[0]
    clear_body = client.split("clearHeldCombatInput = function()", 1)[1].split(
        "UserInputService.WindowFocusReleased", 1)[0]
    has(equip, "ShotBufferPolicy.cancel(pendingShot)", "weapon swap cancels buffered press")
    has(reload_body, "ShotBufferPolicy.cancel(pendingShot)", "reload cancels buffered press")
    has(clear_body, "ShotBufferPolicy.cancel(pendingShot)", "menu/focus cancel buffered press")

    # Per-shot and per-frame raycast helpers reuse their parameter objects.
    if client.count("RaycastParams.new()") != 2:
        raise AssertionError("client must construct exactly two persistent RaycastParams")
    for needle in ("local shotRaycastParams = RaycastParams.new()",
                   "local shotRaycastIgnore = {}",
                   "local movementRaycastParams = RaycastParams.new()",
                   "local movementRaycastIgnore = {}"):
        has(client, needle, "client persistent raycast params")
    movement = client.split("local function makeMovementRaycastParams(character)", 1)[1].split(
        "local function isWallRunnable(", 1)[0]
    if "RaycastParams.new()" in movement:
        raise AssertionError("movement raycast helper must not allocate RaycastParams per probe")
    for needle in ("movementRaycastIgnore[1] = character",
                   "movementRaycastIgnore[2] = workspace.CurrentCamera",
                   "movementRaycastParams.FilterDescendantsInstances = movementRaycastIgnore",
                   "return movementRaycastParams"):
        has(movement, needle, "movement raycast reuse")
    fire = client.split("local function fireWeapon(weaponId)", 1)[1].split(
        "local function quickThrowKnife()", 1)[0]
    if "RaycastParams.new()" in fire:
        raise AssertionError("fireWeapon must not allocate RaycastParams per shot")
    for needle in ("shotRaycastIgnore[1] = player.Character",
                   "shotRaycastIgnore[2] = workspace.CurrentCamera",
                   "shotRaycastParams.FilterDescendantsInstances = shotRaycastIgnore",
                   "workspace:Raycast(ray.Origin, ray.Direction.Unit * config.range, shotRaycastParams)",
                   "visuals:drawTracer(ray.Origin, ray.Direction.Unit, length, nil, weaponId)"):
        has(fire, needle, "local shot raycast and weapon tracer identity")

    # Weapon-specific tracer identity remains inside the existing pooled effect.
    vfx = read("src/shared/CombatVfxProfile.luau")
    for needle in ("Profile.TRACER_MAX_LENGTH = 36",
                   "function Profile.tracerStyle(weaponId, distance)",
                   'AssaultRifle = { width = 0.047',
                   'VectorSMG = { width = 0.036',
                   'Shotgun = { width = 0.075',
                   'Sniper = { width = 0.060',
                   "base.length * style.lengthScale",
                   "base.duration * style.durationScale"):
        has(vfx, needle, "per-weapon tracer policy")
    visuals = read("src/client/WeaponVisuals.luau")
    tracer = visuals.split("function WeaponVisuals:drawTracer(", 1)[1].split(
        "local function colorFromChannels(", 1)[0]
    for needle in ("accentColor, weaponId)", "CombatVfxProfile.tracer(range)",
                   "CombatVfxProfile.tracerStyle(weaponId, range)",
                   "style.width", "style.endWidth", "style.alpha", "style.duration",
                   "style.tint[1]", "self:_spawnTransient({"):
        has(tracer, needle, "pooled weapon-specific tracer drawing")
    if "Instance.new(" in tracer or "TweenService" in tracer or "Debris" in tracer:
        raise AssertionError("tracer styling must use the existing transient pool")
    has(client, "visuals:drawTracer(message.origin, unit, fullLength, nil, message.weaponId)",
        "remote player tracers use their weapon signature")
    has(client, "visuals:drawTracer(message.origin, message.direction.Unit, distance, accent)",
        "bot tracer budget call remains intact")

    # Remote fire occlusion reuses one RaycastParams and one filter table.
    if visuals.count("RaycastParams.new()") != 1:
        raise AssertionError("WeaponVisuals must construct exactly one persistent occlusion RaycastParams")
    audio = visuals.split("function WeaponVisuals:playFireSound(", 1)[1].split(
        "return WeaponVisuals", 1)[0]
    if "RaycastParams.new()" in audio:
        raise AssertionError("remote shot occlusion must not allocate per shot")
    for needle in ("table.clear(occlusionRaycastIgnore)",
                   "occlusionRaycastParams.FilterDescendantsInstances = occlusionRaycastIgnore",
                   "workspace:Raycast(\n            camera.CFrame.Position, origin - camera.CFrame.Position, occlusionRaycastParams)"):
        has(audio, needle, "occlusion raycast reuse")

    docs = read("docs/RIVALS_QUALITY_BENCHMARK.md") + read("docs/RIVALS_PARITY.md")
    for needle in ("ShotBufferPolicy", "tracerStyle"):
        has(docs, needle, "documentation names the delivered lot")

    print("IRON YARD shooting-feel, tracer identity and per-shot budget contract: OK")


if __name__ == "__main__":
    main()
