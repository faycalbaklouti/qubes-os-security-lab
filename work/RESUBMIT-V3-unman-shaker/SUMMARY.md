# RESUBMIT-V3-unman-shaker: SUMMARY

This lane brought our two open PRs in unman/shaker, #36 and #37, to the standards of 15 Dec 2026, as their code
author. Both keep their code and their single commit unchanged. Both had clean shape rounds on their exact trees.
Each has a new body written by `prose_writer.py` and cut by one prose round, plus a proof page with the per-step
model line. Both are queued as `pr-keep`. The lane ran on Claude Opus 5.5, the writer gate's model while Fable 5.2
access is constrained.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [unman/shaker#36](https://github.com/unman/shaker/pull/36) `[sec:mid]` | keep: head `45a0870`, tree `bf2de574`, no push, title unchanged | 1 commit, no test in it (the repository has no tests or CI): nothing to split | `1 file changed, 3 insertions(+)` before and after | `sh -n`, `dash -n`, `shellcheck -s sh` on `main` and head, the same two notes on both (`PR-36/logs/checks.txt`). End-to-end proof of this exact tree from 15 Dec reused: per-repository rule on debian-13-xfce with the formula's states, three trees; default `ask` rule with the real dom0 prompt on bare metal, three trees; normal use | `proof-for-publish/unman__shaker__git-repo-argument-debian/` (page of 15 Dec, tracker c0f8d995, with the model line brought up to date; README only) | `JUDGE-QUEUE/items/RESUBMIT-V3-unman-shaker-PR-36.json` |
| [unman/shaker#37](https://github.com/unman/shaker/pull/37) `[bug:mid]` | keep: head `8958e89`, tree `a01e116d`, no push, title unchanged | 1 commit, no test in it: nothing to split | `4 files changed, 160 insertions(+), 108 deletions(-)` before and after | Both files equal GitHub's published files (sha256 checked 16 Dec); key listing (`PR-37/logs/checks.txt`). Proof reused: 12 Dec live runs on Qubes OS 4.3.2 (both install states, Fedora 44 qubes), 15 Dec container runs on Fedora 42, 43 and 44 (18 runs: `main`, PR, reverted, key file only, with and without the import) | `proof-for-publish/unman__shaker__gh-signing-key/` (same path as the page of 12 Dec: new README, `containers/` added, `logs/` unchanged) | `JUDGE-QUEUE/items/RESUBMIT-V3-unman-shaker-PR-37.json` |

STATUS_PLACEHOLDER_SECTIONS
