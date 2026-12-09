"""Static regression for the authoritative elimination ticker.

The feed is presentation-only: the server still owns attribution, and the
client must reject host-hostile payloads instead of echoing them in the HUD.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
POLICY = (ROOT / "src/shared/KillFeedPolicy.luau").read_text(encoding="utf-8")
CLIENT = (ROOT / "src/client/KillFeed.client.luau").read_text(encoding="utf-8")
WEAPON = (ROOT / "src/server/WeaponService.luau").read_text(encoding="utf-8")
BOTS = (ROOT / "src/server/BotService.luau").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github/workflows/rojo-build.yml").read_text(encoding="utf-8")

# The policy stays pure: it validates formatting, it never touches engine APIs.
for forbidden in ("game:GetService", "Instance.new", "Workspace", "Players"):
    assert forbidden not in POLICY, f"KillFeedPolicy must stay pure: {forbidden}"
assert "KillFeedPolicy.MAX_NAME" in POLICY
assert "attackerIsBot" in POLICY and "targetIsBot" in POLICY
assert "0 / 0" not in POLICY, "NaN guard must use a value comparison, not division"

# The client requires the policy and no longer builds an echo string itself.
assert 'WaitForChild("KillFeedPolicy")' in CLIENT
assert "KillFeedPolicy.describe(info, player.UserId)" in CLIENT
assert '"  >  "' not in CLIENT, "Raw attacker > target concatenation must be gone"
assert "KillFeedPolicy.background(row.role)" in CLIENT
assert 'Name = "RoleStripe"' in CLIENT
assert 'Name = "HeadshotBadge"' in CLIENT
assert "TextScaled = true" in CLIENT, "Weapon tags must fit narrow mobile rows"
assert "table.unpack(row.accent)" in CLIENT
assert "RenderStepped" not in CLIENT, "No per-frame work in the kill feed"
assert "PracticeMode.active(player)" in CLIENT
assert "IronYardBriefingOpen" in CLIENT

# Every authoritative elimination payload carries identity for own-kill/death
# highlighting; bots never masquerade as the local player.
for source, name in ((WEAPON, "WeaponService"), (BOTS, "BotService")):
    assert source.count("remotes.KillFeed:FireAllClients") >= 1
    assert "attackerUserId" in source and "targetUserId" in source, name
    assert "attackerIsBot" in source and "targetIsBot" in source, name
    for block in source.split("remotes.KillFeed:FireAllClients")[1:]:
        head = block.split("})", 1)[0]
        assert "attackerUserId" in head and "targetUserId" in head, name
        assert "attackerIsBot" in head and "targetIsBot" in head, name
        assert "weapon" in head and "headshot" in head, name

# Bots must never claim a player user id.
bot_payload = BOTS.split("remotes.KillFeed:FireAllClients", 1)[1].split("})", 1)[0]
assert "attackerUserId = 0" in bot_payload
assert "attackerIsBot = true" in bot_payload

assert "./luau scripts/test_kill_feed_policy.luau" in WORKFLOW
print("IRON YARD kill feed contract: validation, identity, weapon tags and mobile fit OK")
