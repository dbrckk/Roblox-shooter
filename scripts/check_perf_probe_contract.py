#!/usr/bin/env python3
"""Static contract for the local F3 performance probe."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")
def main():
    policy = read("src/shared/FrameTimeStats.luau")
    assert "GetService" not in policy, "FrameTimeStats must stay pure"
    for needle in ("function FrameTimeStats.push", "function FrameTimeStats.summary",
                   "function FrameTimeStats.verdict", "DESKTOP_BUDGET_MS = 16.7",
                   "TOUCH_BUDGET_MS = 33.3"):
        assert needle in policy, f"FrameTimeStats missing {needle!r}"
    probe = read("src/client/PerfProbe.client.luau")
    for needle in ("Enum.KeyCode.F3", "Stats.push(state, dtMs)", "Stats.summary(state)",
                   "ScreenGui", "script.Destroying:Connect", "Heartbeat"):
        assert needle in probe, f"PerfProbe missing {needle!r}"
    assert "RemoteEvent" not in probe and "InvokeServer" not in probe, "PerfProbe must stay local"
    workflow = read(".github/workflows/rojo-build.yml")
    assert "./luau scripts/test_frame_time_stats.luau" in workflow
    assert "python3 scripts/check_perf_probe_contract.py" in workflow
    print("IRON YARD perf probe contract: OK")
if __name__ == "__main__":
    main()
