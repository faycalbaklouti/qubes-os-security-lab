# qubes-core-admin#1019: the fix and its tests as two commits, checked one by one

[QubesOS/qubes-core-admin#1019](https://github.com/QubesOS/qubes-core-admin/pull/1019) lets `admin.vm.firewall.Set` and `admin.vm.notes.Set` accept an empty payload again, so deleting the last firewall rule, cloning or restoring a qube with an empty rule list, and clearing notes work on `main`. The live test is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41ee18b120dedbb91467188101b4c73139be144e/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md). This page covers the split of the PR into two commits on 16 Dec 2026.

## The commits

| Commit | What it changes |
|---|---|
| `Allow empty payload in firewall.Set and notes.Set` | `qubes/api/admin.py` |
| `tests: set an empty firewall rule list and empty notes` | `qubes/tests/api_admin.py`; the tests fail without the fix |

The base is `main` at `d6f47cb4`. After the second commit the tree is `47280d1d9b50bb7daa09331e68da5c96b7bbaebe`, the tree of the PR's earlier rework.

The live test installed a `qubes/api/admin.py` with sha256 `6de92912346e9485fd24a4a3dcaf21a1b35723a0d00dc3e16c4a06046677bc95` (`arm-fix.txt`, line 9, on the live test page). The fix commit's `qubes/api/admin.py` has the same sha256. Since the base, `main` has changed only `qubes/tests/api_admin.py` among these files (56b3b941) and nothing under `qubes/api/`.

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container, one run at a time (`ci/*/versions.txt` has the tool versions).

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` d6f47cb4 (`ci/base-d6f47cb4`) | 14 failed, 1064 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `7539c660` Allow empty payload in firewall.Set and notes.Set (`ci/1019-c1`) | 14 failed, 1064 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `b89a29e0` tests: set an empty firewall rule list and empty notes (`ci/1019-c2`) | 14 failed, 1065 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in every run (`ci/*/failed-ids.txt`). They are storage and pool tests (42 in `qubes/tests/storage_reflink.py`, 4 in `storage_file.py`, 4 initial-pool tests in `app.py`) that make ext4, xfs or btrfs file systems, and the container has no `mkfs` for them (`ci/*/tests.log`).

## The new tests fail without the fix

Only `test_587_firewall_set_empty` and `test_notes_set` in `qubes/tests/api_admin.py` ran:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests (`ci/1019-arm1`) | 2 failed, 302 deselected |
| 2 | the final tree (`ci/1019-arm2`) | 2 passed, 302 deselected |
| 3 | the final tree with the fix commit reverted (`ci/1019-arm3`) | 2 failed, 302 deselected |
| 4 | the branch merged into `main` fb2b66d8 (`ci/1019-merge-main`) | 2 passed, 303 deselected |

## Files

Each folder in `ci/` holds one run: `env.txt` (commit, tree, time, image), `exit-codes.txt`, `tests.log`, `failed-ids.txt`, and for whole-suite runs `versions.txt`, `pylint.log`, `mypy.log` and `black.log`. `scripts/ci-run.sh` and `scripts/jobs.sh` ran them.

Written with AI assistance: AI models found the regression, wrote the patch and this page, and ran the tests in a container, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1019 -->
## Models used for each step of QubesOS/qubes-core-admin#1019

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json names no finder for this PR or QubesOS/qubes-issues#11400) |
| verification | unknown for the live run of 12 Dec (attribution.json); Claude Fable 5.2 (unit arms and lint, 14 Dec, lane RESUBMIT-CODE-core-admin-w2c); Claude Opus 5.5 (this lane: CI on main and each commit, unit arms, tests on the merge with main) |
| code | Claude Opus 5.5 (the two production lines and the notes test case, 12 Dec, session FW44; attribution.json); Claude Fable 5.2 (the firewall test and the fix commit's message, lane RESUBMIT-CODE-core-admin-w2c, 14 Dec); Claude Opus 5.5 (this lane: the split and the tests commit's message) |
| review | unknown before the PR was opened (attribution.json), Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon, GPT 6.3 Astra (council RESUBMIT-CODE-core-admin-w2c-PR1019, rounds 1-4, 14 Dec; shape round 4 all ship), GPT 6.3 Astra (this lane: plan round 1, shape round 2, prose cut and reader round 1 on body and title) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; its writer gate chose Opus 5.5 because Fable access is constrained, MODEL.txt); cuts by GPT 6.3 Astra; the disclosure sentence and one fact restored after the cut by Claude Opus 5.5 (this lane) |
| kind judgement | bug:mid kept: Claude Opus 5.5 (this lane); GPT 6.3 Astra agreed in plan round 1 |
| proof readme | Claude Opus 5.5 (this lane: the per-commit page; the live page is the published one of 12 Dec) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1019 -->
