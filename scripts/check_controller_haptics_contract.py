#!/usr/bin/env python3
"""Static contract for client-only gamepad haptic feedback.

Haptics are cosmetic: no remote, no server write, no score or damage read,
bounded amplitude/duration, silenced by Roblox reduced motion and the system
menu, and only driven for a supported gamepad that is the active device.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def without_comments(source):
    return "\n".join(
        line for line in source.splitlines() if not line.lstrip().startswith("--")
    )


def main():
    policy = read("src/shared/ControllerHapticsPolicy.luau")
    module = read("src/client/ControllerHaptics.luau")
    code = without_comments(module)
    client = read("src/client/init.client.luau")
    workflow = read(".github/workflows/rojo-build.yml")

    # The policy stays pure and bounded.
    for forbidden in ("GetService", "Instance.new", "HapticService", "Players", "Workspace"):
        assert forbidden not in policy, f"ControllerHapticsPolicy must stay pure: {forbidden}"
    assert "Policy.MAX_AMPLITUDE = 0.75" in policy
    assert "Policy.MAX_DURATION = 0.18" in policy
    for event in ("Fire =", "FireHeavy =", "Hit =", "Headshot =", "Kill =", "Damaged =", "Reload ="):
        assert event in policy, f"missing haptic event {event}"
    assert "function Policy.pulse" in policy
    assert "function Policy.enabled" in policy
    assert "function Policy.fireEvent" in policy
    assert "function Policy.hitEvent" in policy
    assert "options.reducedMotion == true" in policy
    assert "options.menuOpen == true" in policy
    assert "now - lastAt < spec.cooldown" in policy

    # Client module: HapticService only, gamepad only, always released.
    assert 'WaitForChild("ControllerHapticsPolicy")' in module
    assert "HapticService:SetMotor(pad, motor, value)" in code
    assert "HapticService:IsMotorSupported(pad, motor)" in code
    assert "UserInputService:GetConnectedGamepads()" in code
    assert "UserInputService:GetLastInputType()" in code
    assert "GuiService.ReducedMotionEnabled == true" in code
    assert "GuiService.MenuIsOpen == true" in code
    for forbidden in ("FireServer", "FireAllClients", "RemoteEvent", "RemoteFunction",
                      "Instance.new", "MouseButton", "MouseMovement", "Enum.KeyCode"):
        assert forbidden not in code, f"ControllerHaptics must not use {forbidden}"
    assert "function Haptics.stopAll()" in code
    assert "setMotor(entry.pad, motorName, 0)" in code, "motor must be released"
    assert "task.delay(pulse.duration" in code
    assert "if tokens[pulse.motor] ~= token then return end" in code, \
        "a newer pulse owns the release"
    assert 'Haptics.pulse("Damaged")' in code
    assert 'IronYardLastHitTime' in code
    assert 'NeonMatchPhase' in code

    # No server file may know about haptics.
    for path in (ROOT / "src/server").glob("*.luau"):
        text = path.read_text(encoding="utf-8")
        assert "HapticService" not in text, f"{path.name} must not touch HapticService"
        assert "ControllerHaptics" not in text, f"{path.name} must not reference haptics"

    # init.client wiring on the existing authoritative events.
    assert 'require(script:WaitForChild("ControllerHaptics"))' in client
    assert "ControllerHaptics.fire(weaponId)" in client
    assert "ControllerHaptics.hit(message.headshot == true, message.killed == true)" in client
    assert 'ControllerHaptics.pulse("Reload")' in client
    assert client.index("visuals:playFireSound(weaponId") < client.index("ControllerHaptics.fire(weaponId)")
    assert client.index("hud:showHitFeedback(message)") < client.index("ControllerHaptics.hit(")

    assert "./luau scripts/test_controller_haptics_policy.luau" in workflow
    assert "python3 scripts/check_controller_haptics_contract.py" in workflow
    print("IRON YARD controller haptics contract: bounds, guards, wiring and authority OK")


if __name__ == "__main__":
    main()
