#!/usr/bin/env python3
"""Static wiring checks for solo-with-AI play in IRON YARD."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")

def has(src: str, items, scope: str):
    for item in items:
        if item not in src:
            raise AssertionError(f"{scope} is missing {item!r}")

def main():
    policy = read("src/shared/SoloPlayPolicy.luau")
    if "GetService" in policy:
        raise AssertionError("SoloPlayPolicy must stay pure")
    has(policy, ("function Policy.canRequest", "function Policy.botTarget",
                 "function Policy.isSoloRound", "SOLO_BOT_CAP = 3"), "SoloPlayPolicy")
    has(read("src/server/BotService.luau"),
        ('require(shared:WaitForChild("SoloPlayPolicy"))',
         "SoloPlayPolicy.botTarget(humans, config.MaxCombatants, config.MaxBots)"), "BotService")
    match = read("src/server/MatchService.luau")
    has(match, ('require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SoloPlayPolicy"))',
                "SoloPlayPolicy.canRequest(requested, candidates)",
                "SoloPlayPolicy.isSoloRound(eligible, duel ~= nil, DuelRoom.isDedicated)",
                '"IronYardSoloActive"'), "MatchService")
    if "candidates < 2" in match:
        raise AssertionError("Gun Game solo must no longer require two humans")
    hub = read("src/client/OperationsHub.luau")
    has(hub, ('GUN GAME (SOLO VS AI)', 'requestMode("GUN_GAME")',
              'SOLO · BOTS ACTIVE'), "OperationsHub")
    has(read("src/client/MatchHud.client.luau"),
        ('"IronYardSoloActive"', 'SEARCHING · NO OTHER PLAYER',
         'PRESS H THEN B FOR SOLO VS AI'), "MatchHud")
    has(read("src/client/RoundResults.client.luau"),
        ('"IronYardSoloActive"', 'SOLO VS AI'), "RoundResults")
    has(read("src/shared/MatchLanguage.luau"),
        ('["SOLO VS AI"]', '["SEARCHING · NO OTHER PLAYER"]',
         '["PRESS H THEN B FOR SOLO VS AI"]'), "MatchLanguage")
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, ("./luau scripts/test_solo_play_policy.luau",
                   "python3 scripts/check_solo_contract.py"), "CI workflow")
    print("IRON YARD solo play contract: OK")

if __name__ == "__main__":
    main()
