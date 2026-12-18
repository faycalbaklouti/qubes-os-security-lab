# ZFS pools keep the empty datasets of removed qubes and disposables (QubesOS/qubes-issues#9855): test of a fix, tracker only

On a ZFS storage pool, every disposable and every removed qube leaves an empty parent dataset behind, and so does every backup. The fix destroys these parent datasets once they are empty, with a non-recursive `zfs destroy`. In the real-ZFS test suite, the 4 tests for leftover datasets failed on the unmodified code and passed with the fix. In live runs on Qubes OS 4.3.2 the fix left no empty datasets behind. The logs are [tc10-before-9855.log](tc10-before-9855.log), [tc10-after-9855.log](tc10-after-9855.log) and [after-9855.log](after-9855.log).

The pull request was never opened. It was ready on 13 Dec 2026, but it was held back to space out new pull requests in qubes-core-admin. On 14 Dec the audit stopped sending non-security changes, so it stays in this tracker. QubesOS/qubes-issues#9855, the user report that it fixes, is still open on 18 Dec.

Leftover datasets:

- `<container>/dispNNNN` for a disposable
- `<container>/<name>` for a removed qube
- `<container>/.exported/<vid>` for a backup

The first version of this proof (`248e3967` in the tracker) tested `c6023498`. Its new test `test_031` failed in its own setup, so that PR was held before it was posted. This version covers commit `6297f849`. `qubes/storage/zfs.py` is unchanged, the tests are corrected, and the real-ZFS suite `TC_10_ZFSPool` ran before and after.

## The commit tested

- Branch: `fix/zfs-remove-empty-parent`
- Commit: `6297f84978534a9072d7a5d750088f3c4a774cbf`
- Tree: `64606fe648665b17d4f2f0420875c02247ce77b0`
- Parent: `origin/main` at `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`

- It is unsigned here. A PR commit would be this tree, signed: compare the tree hash, which signing does not change.
- The file `qubes/storage/zfs.py` is byte-identical to the one in `c6023498`, which the live runs below used. `git diff c6023498 6297f849 -- qubes/storage/zfs.py` is empty.
- The test changes against `c6023498`:
  - `test_031` now gives its `snap_on_start` root a source volume that belongs to another VM, as a template does.
  - `test_012` now checks that the export dataset `.exported/<vid>` is removed at the end of the export.
  - The new `test_032` covers the cache update in `clone_snapshot_to_volume_async()`.
  - The 90-line test with a fake `zfs` in `TC_01` was dropped, because the real-pool suite now tests the same behaviour. The one thing it checked that `TC_10` does not is the guard that skips the pool container itself, which no current caller passes.
- The commit cherry-picks cleanly onto release4.3 at `d092db8b`, as `951bde70`, and the real-pool suite passes there too ([tc10-release4.3-cherry-pick.log](tc10-release4.3-cherry-pick.log)).

## Tests on a real ZFS pool

`TC_10_ZFSPool` is the real-ZFS suite in `qubes/tests/storage_zfs.py`. The CI job `checks:tests` of core-admin installs OpenZFS and runs it through `./run-tests`. It ran here with the environment that `run-tests` sets up:

- `setup.py egg_info --egg-base test-packages`
- `PYTHONPATH=test-packages:../qubes-core-qrexec`
- `QUBES_TEST=1`
 The test fixture creates the real zpool `testpool` on a sparse file and destroys it afterwards.

| | |
|---|---|
| System | Ubuntu 24.04.5 LTS, kernel `7.0.0-1021-aws`, boot_id `f5499e3c-8777-430a-b19c-e05bdad32330` |
| OpenZFS | userland `2.2.2-0ubuntu9.5`, kernel module `2.4.1-1ubuntu5.1` |
| Python | 3.12.3, pytest 7.4.4 |
| `qubes-core-qrexec` | `main` at `af10573`, on `PYTHONPATH` |
| KSM | on at this host. These tests only check which datasets exist, so it doesn't affect them, and no timing or memory is measured |

| Run | Result | Log |
|---|---|---|
| Unmodified `main` `d6f47cb4` (21 tests) | 21 passed | [log](tc10-main-baseline.log) |
| `main`'s `zfs.py` with this commit's tests (24 tests) | 4 failed (`test_010`, `test_012`, `test_030`, `test_031`), 20 passed | [log](tc10-before-9855.log) |
| This commit | 24 passed | [log](tc10-after-9855.log) |
| This commit, all of `storage_zfs.py` (`TC_01` + `TC_10`) | 33 passed | [log](storage-zfs-all-after-9855.log) |
| `release4.3` + cherry-pick | 24 passed | [log](tc10-release4.3-cherry-pick.log) |

In the "before" run, every failure is the dataset that should be gone:

```text
FAILED test_010_create_remove_saveonstop: testpool/vms/test-inst-appvm exists when it should not
FAILED test_012_export_import: testpool/vms/.exported/testpool_vms_test-inst-appvm_root exists when it should not
FAILED test_030_remove_cleans_parent_dataset: testpool/vms/test-inst-appvm exists when it should not
FAILED test_031_remove_after_stop_cleans_dispvm_parent: testpool/vms/test-inst-disp exists when it should not
```

Each test below fails when its part of the fix is removed. The mutants were not committed ([mutants-9855.log](mutants-9855.log)):

- Without the parent cleanup in `ZFSVolume.remove()`, three tests fail: test_010, test_030 and test_031.
- Without the parent cleanup in `ZFSVolume.export_end()`, `test_012` fails.
- Without `_ack_exists_nl(dest)` in `clone_snapshot_to_volume_async()`, test_032 fails.

`test_032` passes on `main` too, because it guards the fix itself. Without the line for the cache, `remove()` skips an export that was never ended, as after an interrupted backup. That happens once an earlier `export_end()` has removed the export dataset. The clone of that export then stays behind with the data of the volume. [mutant-M3-unfinished-export.log](mutant-M3-unfinished-export.log) lists the pool after `remove()`, with and without the line.

Lint ([lint-9855.log](lint-9855.log)):

- black 26.12.0 `-l80 --check` is clean.
- pylint 4.2.0 with the `.pylintrc` of the repository rates both files 10.00/10.
- mypy 2.4.1 reports no error in `zfs.py`. It reports one error in `qubes/vm/dispvm.py:773`, which it also reports on unmodified `main`.

## Live runs on Qubes OS 4.3.2

The first proof's live runs used the same `zfs.py` as this commit.

- Qubes OS 4.3.2 ran nested under KVM, with KSM on at the KVM host. No timing is claimed: the runs check the lifecycle of datasets and that data persists.

| | |
|---|---|
| dom0 | boot_id `aee693a0-2753-4b96-8692-e8e67314f7e2`, kernel `6.18.64-1.qubes.fc41.x86_64` |
| Xen | `4.19.6` |
| OpenZFS | `2.4.5-1`, built for the dom0 kernel |
| Before | `qubes-core-dom0-4.3.55-1.fc41`, built from stock `release4.3` |
| After | `qubes-core-dom0-4.3.55-2.if7.fc41`: the same build with `c6023498` cherry-picked, which is `30dc971e` on `d092db8b` |

| Check on testpool/vms | Stock | Patched |
|---|---|---|
| 2 disposables run and closed (`qvm-ls` shows 0 `disp*`) | 2 empty datasets left: `disp3646`, `disp7347` | none left |
| An app qube created and removed | its dataset left behind | removed (the patched run also checked that its private data survived a restart first) |
| A disposable template removed | its dataset left behind | removed |
| VM parent with a manual `@user-keep` snapshot, `qvm-remove` | not run | volume removed; parent and `@user-keep` kept |
| `qvm-backup` (`export()` + `export_end()`) | not run live (`TC_10` `test_012` above shows `main` leaving the export dataset) | export dataset removed |

On stock, the datasets left behind were `testpool/vms/e2e-if7-app` and `testpool/vms/e2e-if7-dvm`. The export dataset is `.exported/<vid>`.

Regression: on the default LVM thin pool, `vm-pool`, an app qube was created, run, shut down and removed with the patched package. The run printed `LVM_APPVM_OK` ([regression-9855.log](regression-9855.log)).

## Not covered

- The live runs used Qubes OS 4.3.2 running nested, with the RPM from `release4.3`. They were not on bare metal or on a 4.4 dom0 with `main`, and they were not repeated for `6297f849`, because only tests changed.
- `TC_10_ZFSPool` ran on Ubuntu 24.04 with the OpenZFS 2.2.2 userland and the 2.4.1 kernel module. CI runs it on Fedora with OpenZFS 2.4.5.
- The interrupted backup of `test_032` and the behaviour of the stock `export_end()` were checked in the real-pool suite only, not live.

## Files

- [tc10-main-baseline.log](tc10-main-baseline.log): `TC_10_ZFSPool` on unmodified `main`.
- [tc10-before-9855.log](tc10-before-9855.log): the `zfs.py` of `main` with the tests of this commit.
- [tc10-after-9855.log](tc10-after-9855.log): this commit.
- [storage-zfs-all-after-9855.log](storage-zfs-all-after-9855.log): all of `storage_zfs.py` with this commit.
- [tc10-release4.3-cherry-pick.log](tc10-release4.3-cherry-pick.log): the cherry-pick onto `release4.3`, and `TC_10_ZFSPool` there.
- [mutants-9855.log](mutants-9855.log): the three scratch mutants.
- [mutant-M3-unfinished-export.log](mutant-M3-unfinished-export.log): the pool listing for the interrupted backup, with and without the line for the cache.
- [lint-9855.log](lint-9855.log): black, pylint and mypy.
- [before-9855.log](before-9855.log), [after-9855.log](after-9855.log), [export-9855.log](export-9855.log) and [regression-9855.log](regression-9855.log): the live runs on Qubes OS 4.3.2.
- [qubes-core-admin-9855.patch](qubes-core-admin-9855.patch): the output of `git format-patch` for `6297f849`, against main.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
