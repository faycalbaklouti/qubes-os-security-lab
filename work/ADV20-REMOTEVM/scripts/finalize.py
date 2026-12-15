#!/usr/bin/env python3
"""Lane dir on aws: build the planned PR body from its visible part and the published
traces, and write the judge-queue manifest."""
import json
import pathlib

LANE = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM")
QUEUE = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items")
SHA = "7448a987bf3890069d0b0b68d721b60727954cf4"
REPO = "https://github.com/faycalbaklouti/qubes-os-security-lab"
NAME = "QubesOS__qubes-core-qrexec__remotevm-transport-target"
PROOF = f"{REPO}/blob/{SHA}/proofs/{NAME}/README.md"
SHOT = f"{REPO}/raw/{SHA}/proofs/{NAME}/screenshots/arm1-stock-G1-filecopy-named-remotevm.png"
VERDICTS = f"{REPO}/blob/{SHA}/proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md"

head = (LANE / "planned/pr-body-head.md").read_text()
assert "@SCREENSHOT_URL@" in head and "@PROOF_URL@" in head
head = head.replace("@SCREENSHOT_URL@", SHOT).replace("@PROOF_URL@", PROOF)
traces = (LANE / "proof" / NAME / "traces.md").read_text()
body = head.rstrip() + "\n\n" + traces.rstrip() + "\n\nFixes QubesOS/qubes-issues#10914\n\nWritten with AI assistance.\n"
assert body.count("<details>") == body.count("</details>") == 5
assert body.count("```") % 2 == 0
assert len(body) < 60000, len(body)
(LANE / "planned/pr-body.md").write_text(body)
tested = (LANE / "planned/tested-paragraph.md").read_text().replace("<PROOF_URL>", PROOF)
(LANE / "planned/tested-paragraph.md").write_text(tested)
print("pr-body.md:", len(body), "characters; visible part:", len(head), "characters,", head.count("\n"), "lines")

P = str(LANE)
manifest = {
    "id": "ADV20-REMOTEVM-10914-pr",
    "lane": "ADV20-REMOTEVM",
    "kind": "new-pr",
    "target": "QubesOS/qubes-core-qrexec (new PR against main af105736920a03d5ad1baa4c0406c67578404d20, "
              "head branch fix/remotevm-transport-target); fixes QubesOS/qubes-issues#10914, which already "
              "covers it, so no new issue",
    "planned": [
        f"{P}/planned/pr-title.txt",
        f"{P}/planned/pr-body.md",
        f"{P}/planned/tested-paragraph.md",
        f"{P}/patches/remotevm-transport-target-main.patch",
        f"{P}/patches/remotevm-transport-target-main.bundle",
        f"{P}/patches/remotevm-transport-target-r43.patch",
        f"{P}/verdicts.md",
        f"{P}/SUMMARY.md",
    ],
    "proof": PROOF,
    "not_before": "",
    "notes": " ".join([
        "SECURITY ITEM, so the spacing for non-security items in qubes-core-qrexec does not apply (rule of 13 Dec);",
        "we have 5 open unreviewed PRs there (#256, #257, #259, #261, #262) and the closed GuiVM PR #260, which this does not reopen or touch.",
        "Proposed tag [sec:low]; the priority judge decides (mid is arguable: the stock ask rules are enough on the calling",
        "system and the dom0 prompt is the only human check, since ask does not work for remote callers, qubes-issues#10913;",
        "low because RemoteVM is opt-in, still has open functional bugs, and the other system must accept the caller for",
        "several qubes). If the judge finds sec not met, retitle [bug:mid]: qubes-issues#10914 is the maintainer's own report",
        "(marmarek, June 2026, open, unassigned, no linked PR, checked 13 Dec 18:20 UTC), so it may go out either way.",
        "Claimed in ISSUE-FIX-CLAIMS.txt.",
        "COMMIT: 96ed05148b42072ef10149eb2f5e29e8a523aab0 on main af105736, tree 750bede58f66cdd538d2f75e1253fad1f9c75e03,",
        "unsigned, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; sign with",
        "C639016166787AC6 and check the signed commit's tree equals that tree. Bundle and patch are in planned[].",
        "Diff: 2 lines in qrexec/policy/parser.py (AllowResolution.execute, RemoteVM branch) plus 3 tests in",
        "qrexec/tests/policy/parser.py (TC_40_evaluate, test_135..137).",
        "THREE ARMS (PROOF-RULES): official 4.3.15-1.fc41 FAIL, 4.3.15 + fix PASS, official again FAIL, live in dom0 as RPMs",
        "(logs/three-arm-sequence/), plus the same three arms from scratch on a second system (logs/rerun-kit-on-second-system/)",
        "and for the unit tests (3 failed / 3 passed / 3 failed). Must-keep-working list of 13 items is in the proof README.",
        "BASELINE RERUN BY ANOTHER AGENT: the judge should run proof/.../rerun-kit/ in dom0 of any Qubes OS 4.3 lab with stock",
        "qubes-core-qrexec 4.3.15 before reading the patch: bash repro-setup.sh; bash repro-run.sh (expect RESULT: FAIL, the",
        "redirect case runs in rvtest-vault); bash repro-cleanup.sh. It creates only rvtest-* qubes and 29-rvtest.policy.",
        "Needs about 2 GB of free Xen memory. This lane's labs are destroyed.",
        "LIVE TEST SCOPE: 4.3.15 with the 4.3 version of the patch (main is 4.4, no 4.4 system); main got unit tests only:",
        "./run-tests in Fedora 41 404 passed on main, 407 with the fix; in the project CI image (Fedora 45) the policy tests",
        "pass and 47 GTK prompt tests fail on untouched main and on the fix alike (icon loader sandbox in a container).",
        "black and pylint clean. The commit does not cherry-pick cleanly to release4.3 (line wrapped differently); the body says so.",
        "FRESHNESS (13 Dec 18:20 UTC): upstream main is still af105736. Open PRs touching the parser: #246, #250, #254 merge",
        "cleanly with this commit (git merge-tree, 0 conflicts); #133 and #169 are stale and conflict with main itself.",
        "MAINTAINER VIEW: only this one place builds the transport argument; requested_target= stays the caller's value on",
        "purpose (qrexec-daemon passes it to dom0 services); uuid_to_name is already used in this file and is needed because",
        "the relay looks the RemoteVM up by name in QubesDB (/remote/<name>).",
        "NOT DONE BY THIS LANE: the Opus 5.5 prose pass and the independent clarity judgement (lanes cannot start subagents;",
        "this lane ran on claude-fable-5-2). Texts follow clear-human-communication as far as the lane could; please judge",
        "and edit. Test qubes are named a20-* and the test build carries the tag 0adv20fix in rpm -q lines; both appear only",
        "as verbatim trace content. The screenshot is a full dom0 screen (QMP dump of the lab VM), checked by eye.",
        "NOT PART OF THIS PR: the other advisory 20 findings were downgraded to non-security bugs and stay in the tracker",
        f"({VERDICTS}); one of them is covered by another contributor's open PR qubes-core-qrexec#250.",
        "Do not mention them in the PR. Nothing was posted by this lane.",
    ]),
}
QUEUE.mkdir(parents=True, exist_ok=True)
(QUEUE / "ADV20-REMOTEVM-10914-pr.json").write_text(json.dumps(manifest, indent=2) + "\n")
json.loads((QUEUE / "ADV20-REMOTEVM-10914-pr.json").read_text())
for p in manifest["planned"]:
    if not pathlib.Path(p).exists() and not p.endswith(("verdicts.md", "SUMMARY.md")):
        raise SystemExit(f"planned file missing: {p}")
print("manifest written:", QUEUE / "ADV20-REMOTEVM-10914-pr.json")
