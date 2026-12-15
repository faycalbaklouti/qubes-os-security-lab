# IF7-fix: held qubes-core-admin PR for QubesOS/qubes-issues#9855 repaired and re-queued

Status: done. The PR for "ZFS: datasets of disposables never get destroyed" is ready for a judge again as `JUDGE-QUEUE/items/IF7-9855-pr-v2.json`. Nothing was posted on GitHub, mailing lists or Matrix. The fix in `qubes/storage/zfs.py` is unchanged. Only the tests and the commit message changed, and the real-ZFS suite `TC_10_ZFSPool` now fails on `main` for the right reason and passes with the fix.

## What was wrong

JQ-IF7 held the item (`../JUDGE-QUEUE/held/IF7-9855-pr.md`) because the committed `test_031_remove_after_stop_cleans_dispvm_parent` raised "snap_on_start specified on 'root' but no volume source set" in its own setup, on `main` and on the fix (`../JQ-IF7/evidence/tc10-*-9855.log`), so core-admin's CI would have gone red.

## What changed (commit `6297f849`, replaces `c6023498`)

Commit `6297f84978534a9072d7a5d750088f3c4a774cbf`, tree `64606fe648665b17d4f2f0420875c02247ce77b0`, parent `origin/main` `d6f47cb4` (still upstream main at 01:35Z), author and committer faycalbaklouti, unsigned, branch `fix/zfs-remove-empty-parent` (`logs/commit-check.log`). `git diff c6023498 6297f849 -- qubes/storage/zfs.py` is empty; the test file changed by +20/-93 lines against `c6023498` (`logs/commit-check.log`), and the whole commit is +165/-6 against `main`.

- `test_031`: its `snap_on_start` root now gets a source volume, made with `get_vol(ONEMEG_SAVE_ON_STOP, ...)` as `test_014`, `test_020` and `test_023` do. Every `ts.TestVM` is named `test-inst-appvm`, so the disposable-like volumes use `vm.name = self.make_vm_name("disp")`; the source then sits under another parent, like a template's root, and the disposable's parent really is empty after `stop()`. It also asserts the source survives.
- `test_012`: one new assertion that `export_end()` removed `.exported/<vid>`. Before this, no test covered the `export_end()` half of the fix.
- `test_032` (new): `remove()` cleans up an export that was never ended after an earlier `export_end()` removed the parent. See "New finding" below.
- `test_030`: docstring corrected (it has no `snap_on_start` volume).
- The 90-line fake-`zfs` test in `TC_01` is dropped, as JQ-IF7 suggested deciding: `TC_10` covers the same behaviour on a real pool, which CI runs. The only branch it alone exercised is the early return for the pool container itself, which no caller passes.
- Commit subject shortened to 49 characters ("storage/zfs: don't leave empty VM datasets behind"), and the paragraph about the clone cache line rewritten (the old reason was wrong). Message: `scripts/commit-msg.txt`.

## Test results on a real ZFS pool (aws4)

Environment: Ubuntu 24.04.5 LTS, kernel 7.0.0-1021-aws, zfs userland 2.2.2-0ubuntu9.5 with kmod 2.4.1-1ubuntu5.1, Python 3.12.3, pytest 7.4.4, qubes-core-qrexec main af10573 on PYTHONPATH, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, KSM on (`/sys/kernel/mm/ksm/run` = 1, `logs/aws4-ksm-and-cleanup.log`; irrelevant for dataset-lifecycle tests). Run the way CI's `run-tests` sets up the environment (`setup.py egg_info --egg-base test-packages`, `PYTHONPATH=test-packages:../qubes-core-qrexec`, `QUBES_TEST=1`); the fixture creates and destroys zpool `testpool` on `/var/tmp/testpool.img`. Script: `scripts/run-tc10.sh`.

| Run | Result | Log |
|---|---|---|
| Unmodified `main` d6f47cb4 | 21 passed, no pre-existing failure | `logs/tc10-main-baseline.log` |
| `main`'s zfs.py + new tests | 4 failed (test_010, test_012, test_030, test_031: "... exists when it should not"), 20 passed | `logs/tc10-before-9855.log` |
| Fix `6297f849` | 24 passed | `logs/tc10-after-9855.log` |
| Fix, all of storage_zfs.py | 33 passed | `logs/storage-zfs-all-after-9855.log` |
| `release4.3` d092db8b + clean cherry-pick (951bde70) | 24 passed | `logs/tc10-release4.3-cherry-pick.log` |

The failing lines before the fix:

```
E       AssertionError: testpool/vms/test-inst-appvm exists when it should not
E       AssertionError: testpool/vms/.exported/testpool_vms_test-inst-appvm_root exists when it should not
E       AssertionError: testpool/vms/test-inst-appvm exists when it should not
E       AssertionError: testpool/vms/test-inst-disp exists when it should not
=========== 4 failed, 20 passed, 9 deselected, 2 warnings in 15.29s ============
```

Mutants (scratch, never committed; `logs/mutants-9855.log`, helper `scripts/mutate.py`):

| Part of the fix removed | Tests that fail |
|---|---|
| parent cleanup in `remove()` | test_010, test_030, test_031 |
| parent cleanup in `export_end()` | test_012 |
| `_ack_exists_nl(dest)` in `clone_snapshot_to_volume_async()` | test_032 |

Lint (`logs/lint-9855.log`): black 26.12.0 `-l80 --check` clean; pylint 4.2.0 with the repo's `.pylintrc` 10.00/10; mypy 2.4.1 finds no error in zfs.py and reports the same `qubes/vm/dispvm.py:773` error on the branch and on unmodified `main`.

## New finding: the clone cache line had no test and a wrong rationale

With only `test_031` fixed, removing the new `_ack_exists_nl(dest)` line still passed 23/23, because `export_end()` looks the child up first and that lookup marks the parent as existing again. So the old commit message ("otherwise a recreated .exported/<vid> ... is left behind on the next export_end()") was wrong. The line matters for a case the fix itself creates. Once `export_end()` destroys `.exported/<vid>` (cached as missing), a later export recreates it unseen. `remove()` then skips an export that was never ended (an interrupted backup) and leaves the export's clone behind, promoted and carrying the volume's data. `logs/mutant-M3-unfinished-export.log` lists the pool after `remove()`: without the line `.exported/testpool_vms_test-inst-appvm_032/<rand>` (1M, with snapshots) remains; with it only `.exported` remains (scratch test `scripts/scratch_m3.py`). `test_032` covers this: it passes on `main` and with the fix and fails without the line. The judge should know the PR's test story: four tests fail on `main`; `test_032` is a guard for the fix itself.

## Proof, planned PR and queue item

- Proof v2 published with publish_and_push.py at tracker `bf90caaf` and logged in ACTIONS.md (`logs/publish-9855.log`): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bf90caaf41583c8fd5ec0989c801ee437fe204c7/proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent/README.md (folder `proof/QubesOS__qubes-core-admin__zfs-remove-empty-parent/`; README, the 8 new logs, IF7's 4 live Qubes 4.3.2 logs, new patch). The export row's stock cell now says "not run live" and points to `test_012` (judge item 4).
- Planned PR: `planned/pr-9855-title.txt` ("storage/zfs: don't leave empty VM datasets behind [bug:mid]") and `planned/pr-9855-body.md` (31.5K chars; lead says it still happens on 4.3.2; names both FIXMEs; plain sentences; TC_10 before/after table visible; folds: TC_10 before/after/lint, live before, live after, live regression; the ", KSM on at L0" label was removed from the live folds' script header lines, the raw logs keep it; `Fixes QubesOS/qubes-issues#9855`; `Written with AI assistance.` last).
- Artifacts: `artifacts/qubes-core-admin-9855.patch` (sha256 8402485999a2fc88292791ddc9fd388fa906749212f7dd3682b90703f819c3ac) and `artifacts/qubes-core-admin-9855.bundle` (sha256 9b6b08a0c15a1c01017261ac5ce24c69d64f7b76211cc76d5bef6f68d0b18098; heads HEAD and refs/heads/fix/zfs-remove-empty-parent at 6297f849; requires d6f47cb4) (`logs/commit-check.log`).
- Queue item: `../JUDGE-QUEUE/items/IF7-9855-pr-v2.json` (kind new-pr; notes carry the signing check, the re-run recipe and the gate checks left to the judge).
- Claim: `QubesOS/qubes-issues#9855 IF7-fix 2026-12-13T01:13:46Z` appended under flock to `../ISSUE-FIX-CLAIMS.txt` (continues IF7's claim).

## Not covered

- The live Qubes OS 4.3.2 runs (nested lab, release4.3 RPM built with `c6023498`) were not repeated, because `zfs.py` is byte-identical and only tests changed.
- TC_10 ran on Ubuntu 24.04 with zfs 2.2.2 userland and the 2.4.1 module, not CI's Fedora with zfs 2.4.5.
- The interrupted-backup case and the stock `export_end()` behaviour were checked in TC_10 only, not live.

## Cleanup and models

- aws4: my scratch dir `/var/tmp/if7fix` is removed; no zpool or `/var/tmp/testpool.img` remains (`logs/aws4-ksm-and-cleanup.log`). JQ-IF7's `/var/tmp/jqif7-zfs` and the zfsutils-linux install are still there on purpose, so the v2 judge can re-run TC_10 in seconds. Remove with `rm -rf /var/tmp/jqif7-zfs && sudo apt-get remove -y zfsutils-linux`.
- Nothing large was written locally.
- Every step ran on claude-opus-5-5. There were no refusals and no fallback model.

## Follow-up (tracker only)

`ZFS_DUMP_POOL_AFTER_EACH_TEST=1` breaks every TC_10 test upstream: `ZFSBase.tearDown()` deletes `self.pool` and then calls `self.dump()`, which uses it (`AttributeError: 'TC_10_ZFSPool' object has no attribute 'pool'`, `logs/harness-dump-hook-bug.log`). It is a test-harness bug found by code use, with no user report, so it stays in the tracker per marmarek's request to prioritise user-reported issues.
