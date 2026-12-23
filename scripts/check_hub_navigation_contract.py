#!/usr/bin/env python3
"""Static contract for keyboard/gamepad back navigation in the hub."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")
def main():
    hub = read("src/client/OperationsHub.luau")
    for needle in ("HubNavigation.backTarget(page)", "Enum.KeyCode.ButtonB",
                   "Enum.KeyCode.Backspace", 'show("base")'):
        assert needle in hub, f"OperationsHub is missing {needle!r}"
    nav = read("src/shared/HubNavigation.luau")
    assert "GetService" not in nav, "HubNavigation must stay pure"
    for needle in ("base = \"home\"", "shop = \"base\"", "preview = \"collection\""):
        assert needle in nav, f"HubNavigation is missing {needle!r}"
    workflow = read(".github/workflows/rojo-build.yml")
    assert "./luau scripts/test_hub_navigation.luau" in workflow
    print("IRON YARD hub navigation contract: OK")
if __name__ == "__main__":
    main()
