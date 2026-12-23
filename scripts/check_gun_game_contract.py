#!/usr/bin/env python3
"""Static wiring checks for the IRON YARD Gun Game public mode."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def has(src: str, items, scope: str):
    for item in items:
        if item not in src:
            raise AssertionError(f"{scope} is missing {item!r}")


def main():
    gun = read("src/shared/GunGame.luau")
    if "GetService" in gun:
        raise AssertionError("GunGame must stay pure")
    has(gun, ('GunGame.LADDER = { "Pistol", "VectorSMG", "Shotgun", "Marksman", "AssaultRifle", "Sniper", "Knife" }',
              "function GunGame.advance"), "GunGame")
    has(read("src/shared/WeaponConfig.luau"),
        ("VectorSMG", "Marksman", "Revolver"), "WeaponConfig")
    service = read("src/server/GunGameService.luau")
    has(service, ("GunGame.advance", '"IronYardGunGameStage"', '"IronYardGunGameWeapon"',
                  "function GunGameService.recordElimination"), "GunGameService")
    has(read("src/server/WeaponService.luau"),
        ("function WeaponService.setForcedWeapon", "state.forcedWeaponId", '"IronYardForcedWeapon"'),
        "WeaponService")
    match = read("src/server/MatchService.luau")
    has(match, ('CombatAwards.setKillListener', 'if mode ~= "GUN_GAME" or phase ~= "LIVE" then return end',
                "ModeService.setHandler(function(player, requested)",
                "ModeService.start()",
                "GunGameService.recordElimination(player, weaponId)",
                "WeaponService.setForcedWeapon(player, stageResult.weaponId)",
                "local gunWinner = mode == \"GUN_GAME\" and GunGameService.winnerUserId() or 0"),
        "MatchService")
    has(read("src/server/ModeService.luau"),
        ('remote.Name = "IronYardRequestMode"', "RemoteGuard.allow(player, \"ModeRequest\")",
         "ModeCatalog.isPublic(requested)"), "ModeService")
    has(read("src/server/CombatAwards.luau"), ("function CombatAwards.setKillListener",
                                              "if killListener then killListener(player, weaponId) end"),
        "CombatAwards")
    has(read("src/client/init.client.luau"),
        ('player:GetAttributeChangedSignal("IronYardForcedWeapon")', 'currentWeaponId ~= forced'),
        "client weapon sync")
    has(read("src/client/MatchHud.client.luau"), ('elseif matchMode == "GUN_GAME"', 'L("STAGE %s")'),
        "MatchHud")
    has(match, ('finalResult.mode = "GUN_GAME"', "GunGameService.stageOf(player)",
                "row.stage = stages[row.userId]"), "MatchService gun game results")
    has(read("src/client/RoundResults.client.luau"),
        ('local isGunGame = snapshot and snapshot.mode == "GUN_GAME"', "GunGame.label(myStanding.stage or 1)",
         'L("GUN GAME VICTORY")', "GunGame.label(row.stage or 1)"), "RoundResults gun game")
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, ("./luau scripts/test_gun_game.luau", "./luau scripts/test_mode_catalog.luau",
                   "python3 scripts/check_gun_game_contract.py"), "CI workflow")
    print("IRON YARD gun game contracts: OK")


if __name__ == "__main__":
    main()
