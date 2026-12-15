#!/usr/bin/env python3
import collections
import datetime
import json
import os
import subprocess
import sys

L = "/srv/lanes/RESUBMIT-CODE-core-qrexec"
R = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-qrexec"
C = "/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-CODE-core-qrexec-263"
PROOF = f"{R}/proof-for-publish/QubesOS__qubes-core-qrexec__263"
prequeue_time = sys.argv[1]
out_path = sys.argv[2]


def git(*args):
    return subprocess.run(["git", "-C", f"{L}/repo", *args], check=True, capture_output=True, text=True).stdout.strip()


head = git("rev-parse", "fix/remotevm-transport-target")
tree = git("rev-parse", "fix/remotevm-transport-target^{tree}")
base = git("rev-parse", "origin/main")
subject = git("log", "-1", "--format=%s", head)
assert head == "f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1", head
assert tree == "ce404c673990757b8aa7b1de00735face6451a8a", tree
assert base == "af105736920a03d5ad1baa4c0406c67578404d20", base
assert git("rev-parse", f"{head}^") == base

models = collections.Counter()
last = None
for line in open(os.environ["PI_SESSION_FILE"], errors="replace"):
    try:
        ev = json.loads(line)
    except ValueError:
        continue
    m = ev.get("message") if isinstance(ev.get("message"), dict) else None
    if m and m.get("role") == "assistant":
        models[f"{m.get('provider')}/{m.get('model')}"] += 1
        last = m.get("timestamp")
assert set(models) == {"anthropic/claude-fable-5-2"}, models
third = (f"{models['anthropic/claude-fable-5-2']} messages up to "
         f"{datetime.datetime.fromtimestamp(last / 1000, datetime.timezone.utc):%H:%M} UTC, all on anthropic/claude-fable-5-2")

planned = [f"{R}/PR-263/{name}" for name in (
    "push.md",
    "qubes-core-qrexec-263-rev.bundle",
    "FACTS.md",
    "DECISION.md",
    "PLAN.md",
    "commit-msg.txt",
    "patches/remotevm-transport-target-main.patch",
    "patches/remotevm-transport-target-r43.patch",
    "style-commit-msg.txt",
    "style-shape.txt",
    "style-proof-readme.txt",
)]
planned.insert(3, f"{PROOF}/traces.md")
for n in (1, 2, 3, 4):
    planned += [f"{C}/round-{n}/SUMMARY.md", f"{C}/round-{n}/RESPONSES.md"]
planned += [f"{C}/round-4/TREE", f"{R}/SUMMARY.md", f"{R}/NOTES.md", f"{R}/TRACKER-NOTES.md"]

notes = "\n\n".join([
    "Security grounds: a compromised qube, which controls only its own qrexec calls and the target it names, gets "
    "its call delivered to the RemoteVM it named after dom0 decided on another one. dom0's decision is the boundary: "
    "the user picks the RemoteVM in the dom0 prompt of an ask rule, or an allow rule redirects the call with target=. "
    "Precondition: RemoteVMs are set up (opt-in and set up by hand; a default install has none), one relay qube "
    "serves two or more of them, and the other system's policy accepts the caller for the qube it named. Shown on "
    "bare-metal Qubes OS 4.3.2 with official qubes-core-qrexec 4.3.15-1: the caller named one RemoteVM, the other "
    "one was typed in the dom0 prompt, the policy daemon logged 'allowed to' the typed one, and the file landed in "
    "the qube the caller named. With packages built with the change the file lands in the chosen qube; with the "
    "official packages back the old result returns. Nothing beyond that is claimed. Kind and priority stay sec:mid: "
    "the earlier judge set them with these grounds, and mid matches the P: default that marmarek gave "
    "QubesOS/qubes-issues#10914.",

    "What changes: one commit replaces the PR's only commit. The fix stays in AllowResolution.execute(). The "
    "RemoteVM branch now reads the name from the entry it already holds (one line, +1 -1); the PR head added a local "
    "and a helper call (+2 -1). Two tests replace three. Diff against main af105736: 79 insertions and 1 deletion on "
    "the PR head, 44 and 1 after. Reasons: DECISION.md.",

    "What the judge does: push.md, step by step. In short: re-read the PR; fetch the bundle; check the tree hash and "
    "the identity; sign with C639016166787AC6 and check that the tree is unchanged; push with --force-with-lease on "
    "b545286f; publish the proof folder as proofs/QubesOS__qubes-core-qrexec__263/, beside the first commit's "
    "record; have the prose step write the body from FACTS.md (folds ready in the proof folder's traces.md) with the "
    "Models used line and the disclosure line; one body edit. The title stays 'policy: pass the resolved target to "
    "the RemoteVM transport [sec:mid]'. No comment: nobody asked anything.",

    "Timing: read anonymously at 19:22 UTC on 14 Dec 2026 (PR-263/live6/), the PR was open with head b545286f on "
    "main af105736, assigned to marmarek, with no review, no review comment and no comment by a person; the only "
    f"comment is the Codecov bot's. At {prequeue_time} UTC the PR record was still byte for byte the same. So "
    "not_before is empty. If somebody has written since, their request comes first and goes back to this lane.",

    "Council: a plan round, two patch rounds and the shape round; the last round is clean and every point is "
    "answered in the RESPONSES.md files. The patch file the shape round read is byte for byte the commit in the "
    "bundle (tree ce404c673990757b8aa7b1de00735face6451a8a, also in round-4/TREE and style-shape.txt).",

    "Checks: xvfb-run ./run-tests in a Fedora 41 container gives 404 passed on main and 406 with the commit; black "
    "and pylint are clean on both; the two new tests fail on main plus tests, pass with the commit and fail with the "
    "line reverted. style-check: commit message 0 failures and 0 warnings; branch 0 failures and 2 test-copy "
    "warnings, with their sentence in NOTES.md; proof README (--kind issue) 0 failures and 0 warnings. The "
    "end-to-end runs (official packages, packages built with the change, official again, twelve must-keep-working "
    "cases) are in the proof folder.",

    "Limits the text keeps: main (4.4) has the unit tests and lint only, and the live runs used the same change on "
    "4.3.15. The run across two systems over SSH was done for the PR's first commit only.",

    "Other items: the body edit TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263 is held by the orchestrator "
    "and must not be applied; the new body replaces it. No PR against release4.3 unless a maintainer asks; the same "
    "change for 4.3 is in the proof folder. Two observations outside the fix are in TRACKER-NOTES.md, and nothing is "
    "queued for them.",

    "Who wrote it: every file of this lane in this item is by Claude Fable 5.2. Ten turns of the lane's first "
    "attempt (16:09 to 16:14 UTC) ran on Gemini 4 Neon after a provider error. They wrote an interim SUMMARY.md, "
    "STATUS and CREDIT-BLIP-HANDOFF.md; the first two were written again and the third is not part of this item "
    "(SUMMARY.md, model record).",
])

item = {
    "id": "RESUBMIT-CODE-core-qrexec-263",
    "lane": "RESUBMIT-CODE-core-qrexec",
    "kind": "pr-revision",
    "target": "QubesOS/qubes-core-qrexec#263",
    "planned": planned,
    "proof": f"{PROOF}/ (not published yet: the judge publishes it as proofs/QubesOS__qubes-core-qrexec__263/ "
             "and puts its permalink where FACTS.md says <PROOF>)",
    "not_before": "",
    "branch": "fix/remotevm-transport-target",
    "base": "main",
    "base_commit": base,
    "replaces_head": "b545286fe3f64a9dad974052978e140a6c5be442",
    "head_commit": head,
    "tree_hash": tree,
    "commit_subject": subject,
    "title_suffix": "[sec:mid]",
    "diff_shortstat": {"pr_head": "79 insertions, 1 deletion", "revision": "44 insertions, 1 deletion"},
    "council_record": C,
    "models": {
        "finding": "Gemini 4 Carbon for the redirect case (attribution record RESUBMIT-ATTRIB/attribution.json, "
                   "entry for this PR: an audit session of 1 Dec 2026, taken from that session's transcript). The "
                   "failure with @default was reported by a person, marmarek, in QubesOS/qubes-issues#10914",
        "verification": "Claude Fable 5.2 (this lane: every test and live run of the revision ran in the first "
                        "attempt before 16:07 UTC). First commit: lane ADV20-REMOTEVM on Claude Fable 5.2, "
                        "reproduced by the judge session JQ-ADV20-REMOTEVM on Claude Opus 5.5 (same attribution "
                        "entry)",
        "patch_commit_message": "Claude Fable 5.2 (this lane; commit f2ac6b7 made at 15:19 UTC)",
        "decision_plan_facts_push_proof_readme_item": "Claude Fable 5.2 (this lane)",
        "review": "council RESUBMIT-CODE-core-qrexec-263, four rounds, each by GPT 6.3 Astra, Gemini 4 Neon and "
                  "Claude Opus 5.5 (twelve critic sessions, each only on its own model): round 1 (plan) blocking "
                  "and answered, round 2 (patch) one blocking point, fixed in the commit message, round 3 (patch) "
                  "clean, round 4 (shape, on tree ce404c67) clean with three ship verdicts. GPT 6.3 Astra and "
                  "Gemini 4 Neon are the reviews from other model families than the author",
        "text": "to be written by the prose step from FACTS.md; the body now on the PR is by Claude Fable 5.2 and "
                "Claude Opus 5.5 (attribution entry)",
        "lane_transcripts": "aws2 /root/.omo/agent/sessions/--srv-lanes-RESUBMIT-CODE-core-qrexec--/ (the same "
                            "runs as /srv/lanes/RESUBMIT-CODE-core-qrexec/attempt-1/out.jsonl, attempt-2/out.jsonl "
                            "and out.jsonl). First attempt: 235 messages on anthropic/claude-fable-5-2, then 10 on "
                            "ai-gateway/gemini/gemini-4-neon (16:09 to 16:14 UTC). Second attempt: 143 messages, "
                            "all claude-fable-5-2 (132 direct, 11 through ai-gateway-anthropic). Third attempt: "
                            + third,
        "gemini_span": "16:09 to 16:14 UTC on 14 Dec, first attempt, after Anthropic answered 'credit balance is "
                       "too low'. Files written in it: CREDIT-BLIP-HANDOFF.md, an interim SUMMARY.md and STATUS. "
                       "None of them is in this item; SUMMARY.md lists what replaced each",
    },
    "notes": notes,
}
with open(out_path, "w") as fh:
    json.dump(item, fh, indent=1, ensure_ascii=False)
    fh.write("\n")
print("wrote", out_path, os.path.getsize(out_path), "bytes;", len(planned), "planned paths; third attempt:", third)
