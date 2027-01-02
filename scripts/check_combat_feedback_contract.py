#!/usr/bin/env python3
"""Contract check for authenticated client combat readouts.

Pure Luau validates real-health-loss math. This checks the actual server/client
wiring without pretending to run Roblox humanoid damage or render the HUD.
"""
from pathlib import Path

root = Path(__file__).resolve().parents[1]

def load(path):
    return (root / path).read_text(encoding="utf-8")

server = load("src/server/WeaponService.luau")
client = load("src/client/init.client.luau")
hud = load("src/client/HudController.luau")
policy = load("src/shared/CombatFeedbackPolicy.luau")
vfx = load("src/shared/CombatVfxProfile.luau")
visuals = load("src/client/WeaponVisuals.luau")
weapons = load("src/shared/WeaponConfig.luau")
remote_budget = load("src/shared/RemoteCombatFxBudget.luau")

def requires(src, needles, label):
    for needle in needles:
        assert needle in src, f"{label}: missing {needle!r}"

requires(policy, (
    "function Feedback.actualDamage(before, after)",
    "function Feedback.readout(kind, damage, headshot, pelletsHit, pelletCount)",
    "function Feedback.markerStyle(priority)",
    "if kind == \"Protected\" then return \"SPAWN SHIELD\" end",
    'if kind ~= "Hit" or not finite(damage) or damage <= 0 then return nil end',
), "Pure feedback")
requires(server, (
    'local FeedbackPolicy = require(shared:WaitForChild("CombatFeedbackPolicy"))',
    "local function sendProtected(player, weaponId)",
    "state.nextProtectedNoticeAt = now + 0.45",
    'sendFeedback(player, { kind = "Protected", weaponId = weaponId })',
    "if SpawnService.isProtected(targetCharacter) then",
    "sendProtected(attacker, weaponId)",
    "local damageAllowed = canDamage(player, opponent, model)",
    'if not targetPlayer and targetCharacter:GetAttribute("IsArenaBot") ~= true then',
    "if damageAllowed and SpawnService.isProtected(model) then",
    "struckShield = true",
    "sendProtected(player, weaponId)",
    "FeedbackPolicy.actualDamage(healthBefore, targetHumanoid.Health)",
    "FeedbackPolicy.actualDamage(oldHealth, humanoid.Health)",
    "message.epoch = weaponRoundEpoch",
    "remotes.WeaponFeedback:FireClient(player, message)",
    "humanoid:TakeDamage(damage)",
    "targetHumanoid:TakeDamage(damage)",
), "Server-owned combat")
assert 'kind = "Miss"' not in server, (
    "Do not replicate unused miss messages on every accepted rifle/shotgun shot"
)
requires(client, (
    'message.kind == "Hit"',
    'message.kind == "Protected"',
    "hud:showHitFeedback(message)",
    "hud:showProtectedFeedback()",
    "visuals:drawConfirmedHit(message.hitPosition, message.headshot, message.killed)",
), "Client reception")

feedback_handler = client.split("remotes.WeaponFeedback.OnClientEvent:Connect", 1)[1].split(
    "remotes.WeaponFx.OnClientEvent:Connect", 1
)[0]
combat = feedback_handler.split('elseif message.kind == "Ammo"', 1)[0]
session_guard = combat.index("PracticeMode.matches(player, message.rangeSession)")
guard = combat.index("FireEpochPolicy.acceptFeedback(message.epoch,")
assert session_guard < guard, "Previous practice visits must be rejected before combat feedback"
for effect in ("hud:showHitFeedback", "visuals:drawConfirmedHit", "hud:showProtectedFeedback"):
    assert guard < combat.index(effect), "Old combat packets must be rejected before any cue"
assert feedback_handler.count("advanceFeedbackEpoch(message.epoch)") == 2
assert "advanceFeedbackEpoch(epoch)" in client.split(
    'workspace:GetAttributeChangedSignal("IronYardFireEpoch"):Connect(function()', 1
)[1].split("end)", 1)[0]
assert "hud:resetCombatFeedback()" in client.split(
    'player:GetAttributeChangedSignal(PracticeMode.ATTRIBUTE):Connect(function()', 1
)[1].split("end)", 1)[0], "Entering or leaving the range must clear any visible cue"
reset = hud.split("function HudController:resetCombatFeedback()", 1)[1].split(
    "function HudController:showProtectedFeedback()", 1
)[0]
requires(reset, (
    "self.hitToken += 1",
    "self.damageReadoutToken += 1",
    "self.eliminationToken += 1",
    "self.hitMarker.Visible = false",
    "self.damageReadout.Visible = false",
    "self.eliminationConfirmation.Visible = false",
    "self.hitConfirmSound:Stop()",
), "Round transition clears and invalidates HUD cues")

requires(hud, (
    'local FeedbackPolicy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatFeedbackPolicy"))',
    'local CombatVfxProfile = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatVfxProfile"))',
    'readout.Name = "DamageReadout"',
    "function HudController:showHitFeedback(message)",
    "function HudController:showProtectedFeedback()",
    'FeedbackPolicy.readout("Hit", message.damage, headshot,',
    "message.pelletsHit, config and config.pellets",
    'FeedbackPolicy.readout("Protected")',
    "CombatVfxProfile.shouldDisplayHit(now,",
    "self.lastConfirmedHudHitPriority = priority",
    "self.damageReadoutToken == token",
    'markerLine("HitArm"',
    'markerLine("EliminationArm"',
    'markerLine("HeadshotChevron"',
    "previous and previous.duration",
    "self.hitMarkerPulse:Play()",
    "hitSound.Parent = SoundService",
    "self.hitConfirmSound = hitSound",
    "FeedbackPolicy.soundVolume(style, self.hitSoundLevel)",
    "if volume > 0 then",
    "if not readoutText then return end",
    "self.hitToken == token",
), "Public HUD")

hit_cue = hud.split("function HudController:showHitFeedback(message)", 1)[1]
marker_gate = hit_cue.index("if not CombatVfxProfile.shouldDisplayHit(now,")
assert hit_cue.index("showDamageReadout(self, readoutText, color,") < marker_gate, (
    "Every validated Hit must refresh the damage text before the marker gate"
)
assert hit_cue.index("if killed then") < marker_gate, (
    "The elimination announcement is independent from the marker gate"
)
assert hit_cue.index("self.hitToken += 1") > marker_gate, (
    "Marker/pulse/sound must stay behind the original priority and cadence gate"
)
assert hit_cue.index("self.hitMarker.Visible = true") < hit_cue.index("if not GuiService.ReducedMotionEnabled then")
assert hit_cue.index("if not GuiService.ReducedMotionEnabled then") < hit_cue.index("self.hitMarkerPulse:Play()")
assert "\n    end\n\n    local volume = FeedbackPolicy.soundVolume" in hit_cue
requires(vfx, (
    "function Profile.hitPriority(headshot, killed)",
    "function Profile.shouldDisplayHit(now, lastAt, lastPriority, priority, lowerPriorityHold)",
), "Kill-first short-lived hit priority")
requires(remote_budget, (
    'local Vfx = require("./CombatVfxProfile")',
    'function Budget.allow(state, now, preset, touch, distance, kind)',
    'if not limit or not Vfx.budget(preset, touch, distance) then return false end',
    'bucket.tokens -= 1',
    'PLAYER = { rate = 10, burst = 3 }',
    'BOT = { rate = 7, burst = 3 }',
), "Bounded remote visual groups")
requires(client, (
    'local remoteFxState = RemoteCombatFxBudget.new()',
    'local ownShot = message.shooterUserId == player.UserId',
    'remoteFxState, os.clock(),',
    'originDistance, "PLAYER")',
    'UserInputService.TouchEnabled, visualDistance, "BOT")',
    'elseif remoteAccepted then',
    '(ownShot or remoteAccepted) and pellets',
), "Human/bot remote group admissions and unthrottled own-shot feedback")
assert client.count('RemoteCombatFxBudget.allow(') == 2, (
    "Exactly two remote visuals pathways must be admitted once per group"
)
pellet_fire = server.split("local function firePelletWeapon(", 1)[1].split(
    "local function createKnifeVisual(", 1
)[0]
requires(pellet_fire, (
    "entry.pellets += 1",
    "pelletsHit += entry.pellets",
    "damage = totalDamage, pelletsHit = pelletsHit",
    "elseif struckShield then",
), "One server-confirmed readout per shell")
accuracy_counter = 'Profile.add(player, "Hits", 1, true)'
assert pellet_fire.count(accuracy_counter) == 1
assert pellet_fire.index(accuracy_counter) > pellet_fire.index("PracticeRange.record(player, weaponId, 1, confirmedHit")
assert 'if confirmedHit and not survivalMode() and not PracticeMode.active(player) then ' + accuracy_counter in pellet_fire
assert pellet_fire.count("sendFeedback(player,") == 1
assert pellet_fire.index("if humanoid.Health < oldHealth then") < pellet_fire.index("pelletsHit += entry.pellets")
requires(client, (
    "visuals:playImpactSound(primaryPosition, message.impactMaterial, message.weaponId)",
    "visuals:playImpactSound(contact.position, contact.material, message.weaponId)",
), "Both world impact branches use the weapon mix")
requires(visuals, (
    "function WeaponVisuals:playImpactSound(position, materialName, weaponId)",
    "sound.Volume = profile.volume * (config and config.surfaceImpactGain or 1)",
), "Keep the surface impact mix independent of hit confirmation")
assert "surfaceImpactGain = 0.45" in weapons.split("Shotgun = {", 1)[1].split("Sniper = {", 1)[0]
print("IRON YARD actual damage, spawn-shield readout, kill priority and remote FX quotas: OK")
