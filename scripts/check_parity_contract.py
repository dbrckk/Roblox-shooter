#!/usr/bin/env python3
"""Static parity inventory: every IRON YARD completeness suite is wired in CI."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def has(src: str, items, scope: str):
    for item in items:
        if item not in src:
            raise AssertionError(f"{scope} is missing {item!r}")


def main():
    doc = read("docs/RIVALS_PARITY.md")
    has(doc, ("# Parité de complétude avec RIVALS", "## Matrice de parité", "## Règles d'intégrité",
              "## Recette Roblox", "## Différé", "SCRAP", "Yard Pass", "Gun Game", "OrderedDataStore"),
        "parity doc")
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, (
        "./luau scripts/test_cosmetics.luau",
        "./luau scripts/test_shop.luau",
        "./luau scripts/test_cases.luau",
        "./luau scripts/test_contracts.luau",
        "./luau scripts/test_season_pass.luau",
        "./luau scripts/test_economy_audit.luau",
        "./luau scripts/test_profile_ledger.luau",
        "./luau scripts/test_mode_catalog.luau",
        "./luau scripts/test_gun_game.luau",
        "./luau scripts/test_league.luau",
        "./luau scripts/test_leaderboard_policy.luau",
        "./luau scripts/test_content_catalog.luau",
        "./luau scripts/test_hud_layout.luau",
        "./luau scripts/test_solo_play_policy.luau",
        "./luau scripts/test_mode_request_policy.luau",
        "./luau scripts/test_render_pipeline_policy.luau",
        "./luau scripts/test_contact_shadow_policy.luau",
        "./luau scripts/test_footstep_dust_policy.luau",
        "./luau scripts/test_controller_haptics_policy.luau",
        "./luau scripts/test_kill_feed_row_pool.luau",
        "python3 scripts/check_footstep_dust_contract.py",
        "python3 scripts/check_controller_haptics_contract.py",
        "./luau scripts/test_hub_navigation.luau",
        "./luau scripts/test_frame_time_stats.luau",
        "./luau scripts/test_weapon_variant_finish.luau",
        "./luau scripts/test_arena_mood_policy.luau",
        "./luau scripts/test_arena_ambience_policy.luau",
        "./luau scripts/test_finisher_card_motion.luau",
        "python3 scripts/check_profile_contract.py",
        "python3 scripts/check_gun_game_contract.py",
        "python3 scripts/check_leaderboard_contract.py",
        "python3 scripts/check_parity_contract.py",
    ), "CI workflow")
    lighting = read("src/client/EnvironmentLighting.client.luau")
    has(lighting, ("SoundService.AmbientReverb", "YardStyle.reverb(arena)"), "arena reverb")
    has(read("src/shared/YardStyle.luau"), ("function Style.reverb(arena)", "ParkingLot", "Hangar"),
        "YardStyle reverb")
    required = (
        "src/shared/Cosmetics.luau", "src/shared/Shop.luau", "src/shared/Cases.luau",
        "src/shared/Contracts.luau", "src/shared/SeasonPass.luau", "src/shared/ModeCatalog.luau",
        "src/shared/GunGame.luau", "src/shared/LeaderboardPolicy.luau",
        "src/server/ProfileLedger.luau", "src/server/ProfileService.luau",
        "src/server/GunGameService.luau", "src/server/LeaderboardService.luau",
        "src/client/FinisherCard.client.luau",
    )
    for path in required:
        if not (ROOT / path).exists():
            raise AssertionError(f"missing parity module {path}")
    print("IRON YARD RIVALS parity inventory: OK")


if __name__ == "__main__":
    main()
