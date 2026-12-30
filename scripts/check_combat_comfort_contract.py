#!/usr/bin/env python3
"""Static contract for the combat-comfort lot.

Checks the pure auto-reload, character-part cache, local shot voice pool and
muzzle-smoke wiring. Structural only: no in-engine FPS or rendering claim.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def has(source, needle, message):
    if needle not in source:
        raise AssertionError(message + ": missing " + repr(needle))


def main():
    auto = read("src/shared/AutoReloadPolicy.luau")
    for forbidden in ("GetService", "Instance.new", "FireServer", "os.clock"):
        if forbidden in auto:
            raise AssertionError("AutoReloadPolicy must stay pure: " + forbidden)
    for needle in ("Policy.RETRY_SECONDS = 0.75", "function Policy.new()",
                   "function Policy.shouldReload(state, now, weaponId, currentWeaponId, loaded,",
                   "if reloading ~= false then return false end",
                   "if not finite(loaded) or loaded ~= 0 then return false end",
                   "if alive ~= true or allowed ~= true then return false end",
                   "state.requestedAt = now"):
        has(auto, needle, "auto-reload policy bounds")

    client = read("src/client/init.client.luau")
    has(client, 'local AutoReloadPolicy = require(shared:WaitForChild("AutoReloadPolicy"))',
        "client requires auto-reload policy")
    has(client, "local autoReload = AutoReloadPolicy.new()",
        "client owns a single auto-reload state")
    feedback = client.split("elseif message.kind == \"Ammo\"", 1)[1].split(
        "remotes.WeaponFx.OnClientEvent", 1)[0]
    for needle in ("AutoReloadPolicy.shouldReload(autoReload, os.clock(),",
                   'message.weaponId, currentWeaponId, message.loaded, message.capacity,',
                   "message.reloading == true, humanoid ~= nil and humanoid.Health > 0,",
                   "not combatInputBlocked()",
                   'workspace:GetAttribute("NeonMatchPhase") == "LIVE"',
                   "PracticeMode.active(player)",
                   "requestReload()"):
        has(feedback, needle, "authoritative empty-mag auto reload")
    if client.count("AutoReloadPolicy.reset(autoReload)") < 3:
        raise AssertionError("auto reload must reset on respawn, epoch and practice changes")
    # Reload request remains the existing guarded client path; no new remote.
    has(client, "remotes.ReloadWeapon:FireServer(currentWeaponId, PracticeMode.session(player))",
        "auto reload uses the existing server-validated reload remote")

    cache = read("src/shared/CharacterPartCache.luau")
    for forbidden in ("GetService", "Instance.new", "FindFirstChild", "WaitForChild"):
        if forbidden in cache:
            raise AssertionError("CharacterPartCache must stay pure: " + forbidden)
    for needle in ("function Cache.new()", "function Cache.resolve(state, character, findHumanoid, findRoot)",
                   "if character == nil then",
                   "if not attached(humanoid, character) then",
                   "state.character = character"):
        has(cache, needle, "character part cache contract")
    has(client, 'local CharacterPartCache = require(shared:WaitForChild("CharacterPartCache"))',
        "client uses the character cache")
    parts = client.split("local function getCharacterParts()", 1)[1].split(
        "local function isGrounded", 1)[0]
    for needle in ("CharacterPartCache.resolve(characterPartsCache,",
                   "character, findCharacterHumanoid, findCharacterRoot)"):
        has(parts, needle, "client character lookup cache wiring")
    if 'FindFirstChildOfClass("Humanoid")' in parts or 'FindFirstChild("HumanoidRootPart")' in parts:
        raise AssertionError("client getCharacterParts must not scan children on every call")
    has(client, "local function findCharacterHumanoid(character)",
        "client resolver defined once")
    visuals = read("src/client/WeaponVisuals.luau")
    has(visuals, 'WaitForChild("CharacterPartCache")', "viewmodel uses the character cache")
    has(visuals, "self.characterParts = CharacterPartCache.new()",
        "viewmodel owns a character cache")
    render = visuals.split("function WeaponVisuals:_render(deltaTime)", 1)[1].split(
        "\nfunction WeaponVisuals:", 1)[0]
    has(render, "CharacterPartCache.resolve(self.characterParts,",
        "viewmodel render resolves once through cache")
    if 'FindFirstChildOfClass("Humanoid")' in render or 'FindFirstChild("HumanoidRootPart")' in render:
        raise AssertionError("viewmodel render must not rescan character children")

    audio = read("src/shared/WeaponAudioPolicy.luau")
    for needle in ("Audio.LOCAL_VOICE_COUNT = 8", "Audio.LOCAL_VOICE_SECONDS = 0.65",
                   "function Audio.claimLocalVoice(voices, now, seconds)",
                   "if #voices < Audio.LOCAL_VOICE_COUNT then",
                   "voice.busyUntil = now + duration"):
        has(audio, needle, "local shot voice pool contract")
    has(visuals, "function WeaponVisuals:_playLocalFireSound(config, origin, mix)",
        "local shot audio method exists")
    local_audio = visuals.split("function WeaponVisuals:_playLocalFireSound(", 1)[1].split(
        "function WeaponVisuals:playFireSound(", 1)[0]
    for needle in ("WeaponAudio.claimLocalVoice(self.localAudioVoices, os.clock())",
                   "voice.emitter = emitter", "voice.sounds = sounds",
                   "sound:Stop()", "sound:Play()"):
        has(local_audio, needle, "local shot audio pool wiring")
    for forbidden in ("Debris", "RaycastParams.new()"):
        if forbidden in local_audio:
            raise AssertionError("local shot audio must not allocate/debris per shot: " + forbidden)
    play = visuals.split("function WeaponVisuals:playFireSound(", 1)[1].split(
        "return WeaponVisuals", 1)[0]
    has(play, "if ownShot then\n        self:_playLocalFireSound(config, origin, mix)\n        return\n    end",
        "own shots take the pooled local audio path")
    has(play, "table.insert(self.remoteSoundEmitters, emitter)",
        "remote spatial emitter path stays intact")
    has(play, "Debris:AddItem(emitter, mix.lifetime)",
        "remote Debris lifetime stays intact")

    smoke = read("src/shared/MuzzleSmokePolicy.luau")
    for forbidden in ("GetService", "Instance.new", "Workspace", "Raycast"):
        if forbidden in smoke:
            raise AssertionError("MuzzleSmokePolicy must stay pure: " + forbidden)
    for needle in ("Policy.BALANCED_INTERVAL = 0.32", "Policy.QUALITY_INTERVAL = 0.20",
                   "function Policy.interval(preset, touch, weaponId)",
                   "if touch == true or preset == \"ECO\" or preset == nil then return math.huge end",
                   "function Policy.shouldEmit(state, now, preset, touch, weaponId)",
                   "function Policy.spec(weaponId)"):
        has(smoke, needle, "muzzle smoke budget policy")
    has(visuals, 'WaitForChild("MuzzleSmokePolicy")', "viewmodel requires smoke policy")
    has(visuals, "self.muzzleSmoke = MuzzleSmokePolicy.new()", "viewmodel owns smoke state")
    muzzle = visuals.split("function WeaponVisuals:drawLocalMuzzleFlash()", 1)[1].split(
        "function WeaponVisuals:_playSoundLayer", 1)[0]
    for needle in ("MuzzleSmokePolicy.shouldEmit(self.muzzleSmoke, os.clock(),",
                   'Player:GetAttribute("IronYardGraphicsPreset")',
                   "MuzzleSmokePolicy.spec(self.currentWeaponId)",
                   'name = "IronYardMuzzleSmoke"',
                   "self:_spawnTransient({", "duration = spec.duration",
                   "priority = 1"):
        has(muzzle, needle, "pooled muzzle smoke wiring")
    if "Instance.new(" in muzzle or "Debris" in muzzle or "TweenService" in muzzle:
        raise AssertionError("muzzle smoke must use the existing transient pool only")
    remote_flash = visuals.split("function WeaponVisuals:drawMuzzleFlash(", 1)[1].split(
        "function WeaponVisuals:drawLocalMuzzleFlash()", 1)[0]
    if "MuzzleSmoke" in remote_flash:
        raise AssertionError("remote muzzle flashes must not add local smoke")

    docs = read("docs/RIVALS_QUALITY_BENCHMARK.md") + read("docs/RIVALS_PARITY.md")
    for needle in ("AutoReloadPolicy", "CharacterPartCache", "MuzzleSmokePolicy",
                   "claimLocalVoice"):
        has(docs, needle, "documentation names the delivered combat-comfort lot")

    print("IRON YARD combat comfort contract: OK")


if __name__ == "__main__":
    main()
