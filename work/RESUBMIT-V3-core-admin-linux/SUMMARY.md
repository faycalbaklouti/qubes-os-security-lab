# RESUBMIT-V3-core-admin-linux: summary (Claude Opus 5.5, 16 Dec 2026)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-core-admin-linux#250](https://github.com/QubesOS/qubes-core-admin-linux/pull/250) | rewrite by removal: only the progress-value fix stays; "print only changed bars" goes to the tracker note RESUBMIT-CODE-core-admin-linux/PR-250/TRACKER-NOTE-print-changed-bars.md; title tag [perf:low] -> [bug:low] | 2 on main 3cddca7: fix ad22ef6 (tree 53f6a748), test 756308e (tree 336b6cd9); no trailers, unsigned | before: 4 files, 177+/54- (c8d3742 on a2ff2c3); after: 2 files, 49+/9- | CI image: black, pylint 10.00/10, mypy clean on every commit; run-tests.sh main 59, fix 59, test commit 61 passed; new test on main 2 failed, with the fix reverted 2 failed | proof-for-publish/QubesOS__qubes-core-admin-linux__250-progress-values/ (live run of 15 Dec on bare-metal Qubes OS 4.3.2 on byte-identical code, plus this lane's CI log) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-linux-PR-250.json (pr-revision) |

## Councils
- RESUBMIT-V3-core-admin-linux-PR-250: round 1 plan, blocking (3 points answered in RESPONSES.md); round 2 patch, clean; round 3 shape, ship, tree 336b6cd93c05e00f6420508ae95fae01eddbda60.
- RESUBMIT-V3-core-admin-linux-PR-250-prose: round 1, the body reader was clean, one title point rejected with evidence (a PR title is the commit subject plus the tag); round 2 clean. body.md is that round's cut text.

## Style-check WARN answers
- commit-msg 1, S11: the dash is the option name `--just-print-progress`.
- shape, same-stmt: `FormatedLine(self.qube.name, S, line)` appears 3 times on main and 3 times on the branch; the commit adds none.
- body, lead: the first sentence names the value `nan` the agent prints, which is the symptom itself.
- body, W11 line 1: the option name and the GUI's line are what a maintainer types and greps; kept.
- body, S6 on the disclosure: the sentence's fixed form.
- proof README: models-line (this file is the proof page, where the list belongs), W11 on provenance lines with hashes, S6/S11 on the fixed-form model line.

## Models, per step (from this lane's transcript and the council records)
- Finding (8 Dec): not recorded.
- Fix and test commits, commit messages, CI runs, PLAN/DECISION/FACTS, proof README: Claude Opus 5.5 (this lane; Fable unavailable at start per family.note).
- Live run on Qubes OS (15 Dec), reused: Claude Opus 5.5, lane RESUBMIT-CODE-core-admin-linux (per its NOTES.md). Its code was not reused; this lane's file is byte-identical to the one it tested (sha256 58f756d6156d4aa0).
- Reviews: GPT 6.3 Astra (plan, patch, shape, both prose rounds).
- PR body: Claude Opus 5.5 via prose_writer.py (MODEL.txt: claude-opus-5-5). The first writer run timed out after 1800 s; the second, with --thinking medium, finished.

## For the judge
- Non-security, no maintainer comment: no reply file. The alternative is closing #250 instead.
- No VM, lab or throwaway qube was started by this lane. The throwaway templates of 15 Dec belong to lane RESUBMIT-CODE-core-admin-linux.
