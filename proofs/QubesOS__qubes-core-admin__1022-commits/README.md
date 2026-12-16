# qubes-core-admin#1022: the fix and its test as two commits, checked one by one

[QubesOS/qubes-core-admin#1022](https://github.com/QubesOS/qubes-core-admin/pull/1022) keeps the internal `features-request` event out of `admin.Events`, so a qube can't stop `qvm-start-daemon` in dom0 with one oversized features request. The live test is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md). This page covers the split of the PR into two commits on 16 Dec 2026.

## The commits

| Commit | What it changes |
|---|---|
| `api/admin: do not send features-request on admin.Events` | one line in `QubesMgmtEventsDispatcher.vm_handler` in `qubes/api/admin.py` |
| `tests: check that admin.Events skips features-request` | `qubes/tests/api_admin.py`; the test fails without the fix |

The base is `main` at `d6f47cb4`. After the second commit the tree is `6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265`, the same tree as the PR's earlier single commit `c15d3ca2`. The live test installed qubes-core-dom0 4.3.53 rebuilt with the same one-line change. Since the base, `main` has changed nothing under `qubes/api/`. The fix commit cherry-picks onto `release4.3` (`d092db8b`) without a conflict.

No code in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or qubes-gui-daemon listens for `features-request` outside their tests (`grep -rn features-request --include=*.py` in clones of 16 Dec).

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container, one run at a time (`ci/*/versions.txt` has the tool versions).

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` d6f47cb4 (`ci/base-d6f47cb4`) | 14 failed, 1064 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `15f36f09` api/admin: do not send features-request on admin.Events (`ci/1022-c1`) | 14 failed, 1064 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `4169ccc3` tests: check that admin.Events skips features-request (`ci/1022-c2`) | 14 failed, 1065 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in every run (`ci/*/failed-ids.txt`). They are storage and pool tests (42 in `qubes/tests/storage_reflink.py`, 4 in `storage_file.py`, 4 initial-pool tests in `app.py`) that make ext4, xfs or btrfs file systems, and the container has no `mkfs` for them (`ci/*/tests.log`).

## The new tests fail without the fix

Only `test_278_events_skip_features_request` in `qubes/tests/api_admin.py` ran:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests (`ci/1022-arm1`) | 1 failed, 303 deselected |
| 2 | the final tree (`ci/1022-arm2`) | 1 passed, 303 deselected |
| 3 | the final tree with the fix commit reverted (`ci/1022-arm3`) | 1 failed, 303 deselected |
| 4 | the branch merged into `main` fb2b66d8 (`ci/1022-merge-main`) | 1 passed, 304 deselected |

## Files

Each folder in `ci/` holds one run: `env.txt` (commit, tree, time, image), `exit-codes.txt`, `tests.log`, `failed-ids.txt`, and for whole-suite runs `versions.txt`, `pylint.log`, `mypy.log` and `black.log`. `scripts/ci-run.sh` and `scripts/jobs.sh` ran them.

Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this page, and ran the tests in a container, with no check by hand.
