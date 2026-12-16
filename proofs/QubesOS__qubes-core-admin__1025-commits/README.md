# qubes-core-admin#1025: the fix and its tests as two commits, checked one by one

[QubesOS/qubes-core-admin#1025](https://github.com/QubesOS/qubes-core-admin/pull/1025) makes qubesd skip a creator qube that no longer exists when a `created-by-*` tag is added, so disposables of a template restored with `qvm-backup-restore --paranoid-mode` can be created again. The live test is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md). That page describes the revision as one commit, `0d9fbc20`. This page covers its split into two commits on 16 Dec 2026.

## The commits

| Commit | What it changes |
|---|---|
| `Tolerate created-by-* tags naming removed qubes` | `qubes/ext/admin.py` and `qubes/ext/gui.py` |
| `tests: add created-by-* tags that name removed qubes` | two tests in `qubes/tests/api_admin.py`; both fail without the fix |

The base is `main` at `a9419362`. After the second commit the tree is `5faa45102323a06f4dcb519afae1453f47b8c6f8`, the tree of `0d9fbc20`. The commit doesn't cherry-pick onto `release4.3`, because the lines around the change differ there. The live test used a backport to v4.3.53 whose changed code lines are the commit's, as its page says.

The live test page says no record names the model that wrote the PR's first version. The later attribution record of 14 Dec does; the table of models for each step on this page comes from it.

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container, one run at a time (`ci/*/versions.txt` has the tool versions).

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` a9419362 (`ci/base-a9419362`) | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `cab7d9b6` Tolerate created-by-* tags naming removed qubes (`ci/1025-c1`) | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `fefba24d` tests: add created-by-* tags that name removed qubes (`ci/1025-c2`) | 14 failed, 1074 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in every run (`ci/*/failed-ids.txt`). They are storage and pool tests (42 in `qubes/tests/storage_reflink.py`, 4 in `storage_file.py`, 4 initial-pool tests in `app.py`) that make ext4, xfs or btrfs file systems, and the container has no `mkfs` for them (`ci/*/tests.log`).

## The new tests fail without the fix

Only `test_563` and `test_644` in `qubes/tests/api_admin.py` ran:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests (`ci/1025-arm1`) | 2 failed, 304 deselected |
| 2 | the final tree (`ci/1025-arm2`) | 2 passed, 304 deselected |
| 3 | the final tree with the fix commit reverted (`ci/1025-arm3`) | 2 failed, 304 deselected |
| 4 | the branch merged into `main` fb2b66d8 (`ci/1025-merge-main`) | 2 passed, 304 deselected |

## Files

Each folder in `ci/` holds one run: `env.txt` (commit, tree, time, image), `exit-codes.txt`, `tests.log`, `failed-ids.txt`, and for whole-suite runs `versions.txt`, `pylint.log`, `mypy.log` and `black.log`. `scripts/ci-run.sh` and `scripts/jobs.sh` ran them.

Written with AI assistance: users reported the bug, and AI models wrote the patch and this page and ran the tests in a container, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1025 -->
## Models used for each step of QubesOS/qubes-core-admin#1025

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | persons (DemiMarie: QubesOS/qubes-issues#8618 and #9963; #9256 also user-reported) |
| verification | Claude Opus 5.5 (lane L1-e2e-dom0, first version; attribution.json); Claude Fable 5.2 (unit runs, CI commands and the live run on Qubes OS 4.3.2, 14 Dec, lane RESUBMIT-CODE-core-admin-w2d); Claude Opus 5.5 (this lane: CI on main and each commit, unit arms, tests on the merge with main) |
| code | Claude Opus 5.5 (the PR's first commit, 12 Dec; attribution.json matched 25 of its 41 added lines); Claude Fable 5.2 (the code, tests and fix message of the revision, 14 Dec, lane RESUBMIT-CODE-core-admin-w2d); Claude Opus 5.5 (this lane: the split and the tests commit's message) |
| review | none recorded before the PR was opened (attribution.json), GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon (council RESUBMIT-w2d-1025, rounds 1-4, 14 Dec; shape round 4 all ship), GPT 6.3 Astra (this lane: plan round 1, shape round 2, prose cut and reader round 1 on body and title; the title's cut and reader turns fell back to Gemini 4 Neon) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; its writer gate chose Opus 5.5 because Fable access is constrained, MODEL.txt); cuts by GPT 6.3 Astra; the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | bug:mid kept: Claude Opus 5.5 (this lane); GPT 6.3 Astra agreed in plan round 1 |
| proof readme | Claude Opus 5.5 (this lane: the per-commit page; the live page is the published one of 14 Dec by Claude Fable 5.2) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1025 -->
