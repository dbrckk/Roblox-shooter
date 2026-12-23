#!/usr/bin/env python3
"""Static wiring checks for the IRON YARD player profile, shop and cases."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def require(condition: bool, message: str):
    if not condition:
        raise AssertionError(message)


def has(src: str, items, scope: str):
    for item in items:
        require(item in src, f"{scope} is missing {item!r}")


def main():
    for path in ("src/shared/Cosmetics.luau", "src/shared/Shop.luau", "src/shared/Cases.luau"):
        require("GetService" not in read(path), f"{path} must stay pure")
    ledger = read("src/server/ProfileLedger.luau")
    require("store:UpdateAsync" not in ledger, "ProfileLedger must not touch DataStores")
    has(ledger, ("Ledger.apply", "duplicateOp", "ClaimMission", "ClaimPassTier", "Shop.priceFor"),
        "ProfileLedger")
    service = read("src/server/ProfileService.luau")
    has(service, ('STORE_NAME = "IronYard_Profile_v1"', "store:UpdateAsync", "HttpService:GenerateGUID",
                  'RemoteGuard.allow(player, "ProfileAction")', "function ProfileService.credit",
                  "function ProfileService.track", '"IronYardScrap"', '"IronYardOwned"',
                  'remote.Name = "IronYardProfileAction"'), "ProfileService")
    has(read("src/server/init.server.luau"),
        ('require(script:WaitForChild("ProfileService")).start()',), "init.server")
    has(read("src/shared/RemoteRatePolicy.luau"),
        ("ProfileAction = { rate = 4, burst = 4 }", "ModeRequest = { rate = 0.5, burst = 2 }"),
        "rate policy")
    awards = read("src/server/CombatAwards.luau")
    has(awards, ("local function creditScrap(player, state, amount)",
                 "ProfileService.credit(player, amount)",
                 'ProfileService.track(player, "elimination", 1)', 'ProfileService.track(player, "headshot", 1)'),
        "CombatAwards")
    has(awards, ("ScrapRewards.Elimination", "ScrapRewards.Victory", "ScrapRewards.Completion",
                 '"IronYardRoundScrap"'), "CombatAwards SCRAP")
    results = read("src/client/RoundResults.client.luau")
    has(results, ('"+%d ROUND XP     /     %d CAREER XP     /     +%d SCRAP"',
                  '"IronYardRoundScrap"', "safeCount(\"IronYardScrap\")"), "RoundResults")
    rewards = read("src/shared/ScrapRewards.luau")
    require("GetService" not in rewards, "ScrapRewards must stay pure")
    has(rewards, ("function ScrapRewards.roundTotal", "function ScrapRewards.format"),
        "ScrapRewards")
    has(read(".github/workflows/rojo-build.yml"), ("./luau scripts/test_scrap_rewards.luau",),
        "CI scrap suite")
    hub = read("src/client/OperationsHub.luau")
    require(hub.count('preview(panel,visuals,"AssaultRifle",{y=204,h=130})') == 3,
            "shop, collection and cases must show the equipped weapon preview")
    has(hub, ("local function claimableCount()", "local ready=claimableCount()",
              'read("IronYardScrap")', 'local wallet=page=="home"'), "hub wallet summary")
    require(hub.count("swatch(panel,item.id,") == 2, "shop and collection need item color swatches")
    has(read("src/shared/Cosmetics.luau"), ("function Cosmetics.swatch(id)",), "Cosmetics.swatch")
    has(service, ("local function publishCaseOutcome(player, outcome)",
                  '"IronYardLastCaseItem"', '"IronYardLastCaseDuplicate"'), "ProfileService case outcome")
    has(hub, ('elseif which=="cases" then', 'profileRemote:FireServer("open",id)',
              '"IronYardLastCaseItem"', 'button(8,t("CASES","CAISSES")'), "hub cases page")
    has(hub, ('if page == "home" and (player:GetAttribute("IronYardLifetimeXP") or 0) <= 0 then',
              '"NEW: play a round, earn SCRAP, spend it in BASE"'), "first session hint")
    has(read("src/client/ArsenalPreview.luau"),
        ("return function(panel,visuals,weaponId,options)", "local config=type(options)==\"table\" and options or {}",
         "math.clamp(tonumber(config.h) or 191,80,191)"), "ArsenalPreview")
    has(service, ("while sessions[player] == session and not session.closing do",
                  "session.wrote = true", "task.wait(2 * attempt)"),
        "ProfileService load retry")
    has(read("src/server/OperatorProfile.luau"),
        ('ProfileService.track(p, "match", 1)', 'ProfileService.track(p, "victory", 1)'),
        "OperatorProfile")
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, ("./luau scripts/test_cosmetics.luau", "./luau scripts/test_shop.luau",
                   "./luau scripts/test_cases.luau", "./luau scripts/test_contracts.luau",
                   "./luau scripts/test_season_pass.luau", "./luau scripts/test_profile_ledger.luau"),
        "CI workflow")
    print("IRON YARD profile shop and cases contracts: OK")


if __name__ == "__main__":
    main()
