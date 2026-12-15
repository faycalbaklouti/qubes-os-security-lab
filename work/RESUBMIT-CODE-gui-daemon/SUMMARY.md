# RESUBMIT-CODE-gui-daemon: summary

Both PRs were rewritten under the rules of 14 Dec 2026 and queued for the judge as pr-revision items. Nothing was pushed or posted.

| PR | keep or rewrite | diff before and after (`git diff --shortstat origin/main`) | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193) | rewrite | 2 files, 123+ 7- → 1 file, 40+ | `make` with `-Werror` and `black` pass on `main` and the revision (no C tests in the repository); end to end on a bare-metal Qubes OS 4.3.2 dom0 with RPMs: xfwm4 minimized 5/5 → 0/5 → 5/5, race 90/105 → 0/105 → 90/105; i3 race 90/105 → 0/105 → 90/105; must-keep list (8 checks) passes on both builds | `proof-for-publish/QubesOS__qubes-gui-daemon__193-revision/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-gui-daemon-193.json`, tree `3988cdb7`, commit `39ccffe8`, not_before empty |
| [QubesOS/qubes-gui-daemon#198](https://github.com/QubesOS/qubes-gui-daemon/pull/198) | rewrite | 2 files, 178+ 38- → 2 files, 41+ 33- (with `-w` 18+ 10-) | `make` with `-Werror` and `black` pass on `main`, the revision, and the revision with #200 on top; Python microphone tests 9/9; end to end on a bare-metal Qubes OS 4.3.2 dom0 with RPMs: slow reader 881,852 → 0 → 881,850 bytes after the detach, reattach 529,052 → 0 → 529,052, setting changes after 64 s → 24 ms; same with the older agent's ring sizes; the qube's own PipeWire agent and the must-keep list pass on both builds | `proof-for-publish/QubesOS__qubes-gui-daemon__198-revision/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-gui-daemon-198.json`, tree `8d6de2cc`, commit `a6e4c06b`, not_before 2026-12-15T16:46:39Z |

## Council

- #193, `COUNCIL/RESUBMIT-gui-daemon-193/`: round 1 plan; rounds 2 to 5 patch; round 6 arbiter, which blocked only on tray-dock evidence on the shipped tree, closed by a rerun of the must-keep list; round 7 shape on tree `3988cdb7`, clean, ship from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. After round 7 only the commit message changed.
- #198, `COUNCIL/RESUBMIT-gui-daemon-198/`: round 1 plan; rounds 2 to 4 patch (round 3 incomplete, cut off by a watcher deadline, its two blocking points fixed; round 4 clean); round 5 shape on tree `8d6de2cc`, clean, ship from GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.
- Every round has SUMMARY.md and RESPONSES.md; each shape folder has TREE.

## Who wrote what

- #193 code and commit message: Claude Fable 5.2. Claude Opus 5.5 wrote two earlier revisions as refusal fallback; they are not submitted (branch `prototype/193-opus-5-5`). The code on the PR today is Gemini 4 Carbon's and is replaced.
- #198 code: the record path by Claude Opus 5.5 (refusal fallback while Claude Fable 5.2 was unavailable, commit c96106f), read line by line and kept by Claude Fable 5.2; the playback flag, two comments and the commit message by Claude Fable 5.2. The code on the PR today is Gemini 4 Carbon's and is replaced.
- Decisions, plans, FACTS, push.md, proof READMEs, queue items, council responses and this file: Claude Fable 5.2, with lane notes and record updates by Claude Opus 5.5 as refusal fallback (no code).
- Gemini: internal notes only, 15:04-15:10 UTC in the first attempt (`notes/gemini-internal/`). Nothing in either item comes from them.
- PR texts: not written here; the prose step writes them from FACTS.md.

## For the judge and the orchestrator

- #198 carries `[sec:high]`, but the issue has `P: default` and no `security` label. The priority judge should look at the tag again.
- #198 not_before follows the brief (24 h after Demi Marie Obenour's comment, which asks for nothing); the workspace rules of 14 Dec say no fixed wait. The orchestrator decides.
- On the lane host the commit-message checker ran without spaCy; push.md asks the judge to run it once with it.
- Findings outside the two fixes are in `TRACKER-NOTES.md` (12 notes, none submitted).
- Duplicate check: no other open PR, judge-queue item or held item covers these revisions (DECISION.md of each PR).

## Lab

Both bare-metal dom0s are back on stock 4.3.20-1 with `rpm -V` clean, i3 removed, no lane qube or process left, and every swap logged in SWAP.log. On one host this lane's `xfwm4 --replace` left the panel without its space at the top of the screen for about 40 minutes and held the display lock for about 35; both were fixed and logged in SWAP.log.
