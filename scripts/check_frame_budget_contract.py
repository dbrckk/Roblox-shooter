#!/usr/bin/env python3
"""Static contract for per-frame client work removed in the budget lot.

The checks are structural only: they prove the redundant lookups and
allocations are gone from the hot callbacks, not a measured FPS gain.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def main():
    client = read("src/client/init.client.luau")
    start = client.index('RunService:BindToRenderStep("IronYardClientCameraFeel"')
    end = client.index("\nenforceFirstPerson()", start)
    render = client[start:end]
    if render.count("getCharacterParts()") != 1:
        raise AssertionError("the camera render step must resolve character parts once per frame")
    for needle in ("local _, humanoid = getCharacterParts()",
                   "if isGrounded(humanoid) then",
                   "hud:updateCrosshair(moveAmount, sprinting)",
                   "hud:setBoostFuel(localBoostFuel / MovementConfig.boostFuelMax)"):
        if needle not in render:
            raise AssertionError("camera render step is missing " + repr(needle))
    if "movementHumanoid" in render:
        raise AssertionError("duplicate character lookup is back in the camera render step")

    visuals = read("src/client/WeaponVisuals.luau")
    if 'local Players = game:GetService("Players")' not in visuals:
        raise AssertionError("WeaponVisuals must cache the Players service at module load")
    start = visuals.index("function WeaponVisuals:_render(")
    following = visuals.find("\nfunction WeaponVisuals:", start + 1)
    render = visuals[start:following if following != -1 else len(visuals)]
    for needle in ("local character = Players.LocalPlayer.Character",
                   'local humanoid = character and character:FindFirstChildOfClass("Humanoid")',
                   'local rootPart = character and character:FindFirstChild("HumanoidRootPart")'):
        if needle not in render:
            raise AssertionError("viewmodel render is missing " + repr(needle))
    if "game:GetService(" in render:
        raise AssertionError("viewmodel render must not resolve a service per frame")
    if "Character.Character" in render or "WaitForChild" in render:
        raise AssertionError("viewmodel render must stay non-blocking")
    print("IRON YARD frame budget contract: OK")


if __name__ == "__main__":
    main()
