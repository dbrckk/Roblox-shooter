#!/usr/bin/env python3
"""Static wiring checks for the IRON YARD ranked leaderboard."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def has(src: str, items, scope: str):
    for item in items:
        if item not in src:
            raise AssertionError(f"{scope} is missing {item!r}")


def main():
    policy = read("src/shared/LeaderboardPolicy.luau")
    if "GetService" in policy:
        raise AssertionError("LeaderboardPolicy must stay pure")
    has(policy, ("function LeaderboardPolicy.canPublish", "function LeaderboardPolicy.format",
                 "function LeaderboardPolicy.displayName"), "LeaderboardPolicy")
    service = read("src/server/LeaderboardService.luau")
    has(service, ('GetOrderedDataStore("IronYardLeagueTopV1", scope)',
                  'scope = "season_" .. League.season(os.time())',
                  'remote.Name = "IronYardLeaderboard"',
                  'RemoteGuard.allow(player, "Leaderboard")',
                  "function LeaderboardService.publish", "GetSortedAsync(false, max)",
                  "Players:GetNameFromUserIdAsync"), "LeaderboardService")
    ranked = read("src/server/Ranked.luau")
    has(ranked, ("LeaderboardService.start()", "LeaderboardService.publish(p.UserId,data)"), "Ranked")
    has(read("src/shared/RemoteRatePolicy.luau"),
        ("Leaderboard = { rate = 0.5, burst = 2 }",), "rate policy")
    hub = read("src/client/OperationsHub.luau")
    has(hub, ('elseif which=="leaderboard" then', 'remote:InvokeServer(10)',
              'IronYardLeaderboard'), "hub")
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, ("./luau scripts/test_league.luau", "./luau scripts/test_leaderboard_policy.luau",
                   "python3 scripts/check_leaderboard_contract.py"), "CI workflow")
    print("IRON YARD ranked leaderboard contracts: OK")


if __name__ == "__main__":
    main()
