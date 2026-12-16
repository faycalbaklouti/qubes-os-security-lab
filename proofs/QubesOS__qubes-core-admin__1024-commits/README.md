# qubes-core-admin#1024: two fixes and their tests as five commits, checked one by one

[QubesOS/qubes-core-admin#1024](https://github.com/QubesOS/qubes-core-admin/pull/1024) fixes two hangs of a backup: a backup to a qube that fails to read its source or is cancelled ([QubesOS/qubes-issues#9739](https://github.com/QubesOS/qubes-issues/issues/9739)), and a backup whose write fails while the send queue is full. The live test is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b0a401bc8ad03ac0bce3a28193ab962b6b629e7e/proofs/QubesOS__qubes-core-admin__1024/README.md). This page covers the split of the PR into five commits on 16 Dec 2026.

## The commits

| Commit | What it changes |
|---|---|
| `tests: fail a backup test that doesn't end` | `run_backup()` cancels a backup after 10 s and fails the test; `set_target_vm()`; `test_030_target_vm_error`, which passes on `main` |
| `backup: close the target's stdin before waiting for it` | fix 1 in `qubes/backup.py` |
| `tests: check that a failed or cancelled backup ends` | `test_031` and `test_032`, which need fix 1 |
| `backup: report write errors when the send queue is full` | fix 2 in `qubes/backup.py` |
| `tests: write errors end a backup with a full queue` | `test_040`, which needs fix 2 |

The base is `main` at `d6f47cb4`. After the fifth commit the tree is `250e367ed3c8a4e22a6cd2415d6bbb89cc84184e`, the tree of the two commits the live test page names. The live test installed qubes-core-dom0 4.3.53 rebuilt with the `qubes/backup.py` change of its patch 0001, then of 0001 and 0002. The changed lines of `qubes/backup.py` in fix 1 and fix 2 here are those of patch 0001 and patch 0002 (sha256 of the `+` and `-` lines: `06107714...` for fix 1, `c345320f...` for fix 2, the same for each patch). Both fix commits cherry-pick onto `release4.3` (`d092db8b`) without a conflict.

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container, one run at a time (`ci/*/versions.txt` has the tool versions).

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` d6f47cb4 (`ci/base-d6f47cb4`) | 14 failed, 1064 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `39af086f` tests: fail a backup test that doesn't end (`ci/1024-c1`) | 14 failed, 1065 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `9650a7c1` backup: close the target's stdin before waiting for it (`ci/1024-c2`) | 14 failed, 1065 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `9133321b` tests: check that a failed or cancelled backup ends (`ci/1024-c3`) | 14 failed, 1067 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `bcc53278` backup: report write errors when the send queue is full (`ci/1024-c4`) | 14 failed, 1067 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `5aa6725d` tests: write errors end a backup with a full queue (run as `67d437fa`, the same tree with an earlier subject) (`ci/1024-c5`) | 14 failed, 1068 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in every run (`ci/*/failed-ids.txt`). They are storage and pool tests (42 in `qubes/tests/storage_reflink.py`, 4 in `storage_file.py`, 4 initial-pool tests in `app.py`) that make ext4, xfs or btrfs file systems, and the container has no `mkfs` for them (`ci/*/tests.log`).

## The new tests fail without the fix

Only `TC_20_BackupTarget` in `qubes/tests/backup.py` ran:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests (`ci/1024-arm1`) | 3 failed, 6 passed, 6 deselected |
| 1a | fix 1 only, with the final tests (`ci/1024-arm4`) | 1 failed, 8 passed, 6 deselected (`test_040_write_error_full_queue`) |
| 2 | the final tree (`ci/1024-arm2b`) | 9 passed, 6 deselected |
| 3 | the final tree with the fix commits reverted (`ci/1024-arm3`) | 3 failed, 6 passed, 6 deselected |
| 4 | the branch merged into `main` fb2b66d8 (`ci/1024-merge-main`) | 9 passed, 6 deselected |

## Files

Each folder in `ci/` holds one run: `env.txt` (commit, tree, time, image), `exit-codes.txt`, `tests.log`, `failed-ids.txt`, and for whole-suite runs `versions.txt`, `pylint.log`, `mypy.log` and `black.log`. `scripts/ci-run.sh` and `scripts/jobs.sh` ran them.

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this page and ran the tests in a container, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1024 -->
## Models used for each step of QubesOS/qubes-core-admin#1024

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | a person (rustybird, QubesOS/qubes-issues#9739) for the reported hang; the full-queue hang seen by Claude Opus 5.5 (12 Dec) and reproduced live by Claude Fable 5.2 (14 Dec) |
| verification | Claude Opus 5.5 (live run of the first version, 12 Dec); Claude Fable 5.2 (live run of the two fixes, the probe and unit arms, 14 Dec, lane RESUBMIT-CODE-core-admin-w2c); Claude Opus 5.5 (this lane: CI on main and each of the five commits, unit arms per fix, tests on the merge with main, patch-to-commit check) |
| code | Claude Fable 5.2 (both fixes, all tests and both fix messages, 14 Dec, lane RESUBMIT-CODE-core-admin-w2c; the first fix's deletion is the same change as in the 12 Dec patch by Claude Opus 5.5); Claude Opus 5.5 (this lane: the five-commit layout, the first fix message without its test paragraph, and the three tests commits' messages) |
| review | none recorded before the PR was opened (attribution.json), Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon, GPT 6.3 Astra (council RESUBMIT-CODE-core-admin-w2c-PR1024, rounds 1-5, 14-15 Dec; shape round 5 all ship), GPT 6.3 Astra (this lane: plan round 1, shape round 2 and shape round 3 on the final series, prose cut and reader round 1 on body and title) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; its writer gate chose Opus 5.5 because Fable access is constrained, MODEL.txt); cuts by GPT 6.3 Astra; the disclosure sentence by Claude Opus 5.5 (this lane); the title cut by GPT 6.3 Astra |
| kind judgement | bug:mid kept: Claude Opus 5.5 (this lane); GPT 6.3 Astra agreed in plan round 1 |
| proof readme | Claude Opus 5.5 (this lane: the per-commit page; the live page is the published one of 14 Dec by Claude Fable 5.2) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1024 -->
