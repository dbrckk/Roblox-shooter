#!/usr/bin/env python3
"""Static contract for reduced-motion-aware winner finisher card."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")
def main():
    policy = read("src/shared/FinisherCardMotionPolicy.luau")
    assert "GetService" not in policy, "FinisherCardMotionPolicy must stay pure"
    for needle in ("NORMAL = { duration = 0.25", "REDUCED = { duration = 0.01",
                   "function Policy.plan"):
        assert needle in policy, f"FinisherCardMotionPolicy missing {needle!r}"
    card = read("src/client/FinisherCard.client.luau")
    for needle in ('WaitForChild("FinisherCardMotionPolicy")',
                   "local ok, reduced = pcall(function() return GuiService.ReducedMotionEnabled == true end)",
                   "FinisherCardMotionPolicy.plan(reduced == true)",
                   "TweenInfo.new(motion.duration)",
                   "task.delay(motion.holdSeconds"):
        assert needle in card, f"FinisherCard missing {needle!r}"
    assert "RemoteEvent" not in card and "FireServer" not in card, "FinisherCard must stay local"
    workflow = read(".github/workflows/rojo-build.yml")
    assert "./luau scripts/test_finisher_card_motion.luau" in workflow
    assert "python3 scripts/check_finisher_card_motion_contract.py" in workflow
    print("IRON YARD finisher card motion contract: OK")
if __name__ == "__main__":
    main()
