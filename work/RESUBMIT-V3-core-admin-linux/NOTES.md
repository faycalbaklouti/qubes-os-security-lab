# RESUBMIT-V3-core-admin-linux lane notes

model: Claude Opus 5.5 (anthropic/claude-opus-5-5; lane.conf and family.note: Fable unavailable at start)
skills loaded: qubes-code-quality, qubes-submission-council, qubes-core-admin-linux repo guide 2026-12-16T02:35:50Z
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md) 2026-12-16T02:35:50Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1) 2026-12-16T02:35:50Z

PR #250 head seen: c8d37420d5a801efe305394182af142cb7da33c7 on base a2ff2c3 (snapshot taken 2026-12-16T01:58:57Z); no reviews, only the codecov bot comment.
main: 3cddca7 (merge of #254 on 2532b67); vmupdate/ on 3cddca7 equals 2532b67 except the new test_export_repo_keys.py.
Earlier rework: lane RESUBMIT-CODE-core-admin-linux (Claude Opus 5.5, 15 Dec) cut #250 to one commit a6a034e (tree 997702d4) on 2532b67, ran the live proof on perf2bm, council stopped at round 2 (3 blocking points, all on the dropped commit 2), nothing queued. Its transcript is not on aws2, so this lane writes the code again itself and reuses only the proof runs, and only if its vmupdate/ tree is identical.

skills loaded: qubes-description-quality, clear-human-communication 2026-12-16T02:41Z (before FACTS.md and texts)
Duplication count (C3.7): FormatedLine(self.qube.name, "err", line): 2 on main, 2 on head; same-stmt WARN counts 3 and 3 (with the stdout form); the commit adds none.
WARN answers: commit-msg-1 S11 is the option name --just-print-progress, not a dash. shape same-stmt: see above.
Commit split: fix ad22ef6 (tree 53f6a748), test 756308e (tree 336b6cd9). CI (ci-run.log): main 59, fix 59, test 61 passed; arms main+test and revert: 2 failed each; black/pylint/mypy clean.
Council RESUBMIT-V3-core-admin-linux-PR-250: r1 plan blocking (answered, RESPONSES), r2 patch clean, r3 shape ship (tree 336b6cd9). Critic GPT 6.3 Astra each round.
Shortstat vs base: posted 4 files 177+/54- (a2ff2c3); now 2 files 49+/9- (3cddca7).
