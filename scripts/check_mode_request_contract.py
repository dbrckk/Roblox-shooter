#!/usr/bin/env python3
"""Static contract for the fair public mode request (majority vote)."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def has(src, items, scope):
    for item in items:
        if item not in src:
            raise AssertionError(f"{scope} is missing {item!r}")


def main():
    policy = read("src/shared/ModeRequestPolicy.luau")
    if "GetService" in policy or "require(" in policy:
        raise AssertionError("ModeRequestPolicy must stay pure")
    has(policy, (
        'Policy.MODES = { "FFA", "GUN_GAME" }',
        "Policy.WINDOW = 45", "Policy.MAX_VOTERS = 24",
        "function Policy.isSupported(", "function Policy.required(",
        "function Policy.new(", "function Policy.clear(", "function Policy.request(",
        "function Policy.summary(",
        'status = "APPLY"', 'status = "VOTE"', 'status = "CURRENT"', 'status = "INVALID"',
    ), "ModeRequestPolicy")

    match = read("src/server/MatchService.luau")
    has(match, (
        'require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModeRequestPolicy"))',
        "local modeVotes = ModeRequest.new()",
        "local function voterPresent(userId)",
        "Players:GetPlayerByUserId(userId) ~= nil",
        "ModeRequest.request(modeVotes, player.UserId, requested,",
        "candidates, os.clock(), publicMode, voterPresent)",
        "ModeRequest.summary(modeVotes, os.clock(), eligible, voterPresent)",
        "ModeRequest.clear(modeVotes)",
        'Workspace:SetAttribute("IronYardModeVote", "")',
        "voteAttribute(decision.mode, decision.count, decision.needed)",
        "voteAttribute(pendingMode, pendingCount or 0, pendingNeeded or 0)",
        'return "VOTE"',
    ), "MatchService")
    # The solo-with-AI behaviour stays intact: a single eligible human still
    # validates through SoloPlayPolicy before the new majority policy runs.
    has(match, ("SoloPlayPolicy.canRequest(requested, candidates)",), "MatchService solo check")
    order = match.index("SoloPlayPolicy.canRequest(requested, candidates)")
    if order > match.index("ModeRequest.request(modeVotes, player.UserId, requested,"):
        raise AssertionError("ModeRequest must run after SoloPlayPolicy validation")
    for needle in ('Workspace:SetAttribute("IronYardNextPublicMode", publicMode)',
                   'Workspace:SetAttribute("IronYardModeVote", "")\n    local remotes'):
        if needle not in match:
            raise AssertionError("MatchService is missing " + repr(needle))

    hub = read("src/client/OperationsHub.luau")
    has(hub, ('workspace:GetAttribute("IronYardModeVote")',
              't("MODE VOTE ", "VOTE MODE ")',
              'MatchLanguage.text(player, modeNotice)'), "OperationsHub")
    language = read("src/shared/MatchLanguage.luau")
    has(language, ('["VOTE"] = "VOTE ENREGISTRÉ",',), "MatchLanguage")

    # The pure suite and this contract are wired in CI and in the parity list.
    workflow = read(".github/workflows/rojo-build.yml")
    has(workflow, ("./luau scripts/test_mode_request_policy.luau",
                   "python3 scripts/check_mode_request_contract.py"), "CI workflow")
    parity = read("scripts/check_parity_contract.py")
    has(parity, ("./luau scripts/test_mode_request_policy.luau",), "parity contract")
    print("IRON YARD mode request contract: OK")


if __name__ == "__main__":
    main()
