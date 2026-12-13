# End-to-end proof: `QubesOS/qubes-core-admin` fix for `QubesOS/qubes-issues#9855`

On a ZFS storage pool, every disposable leaves an empty `<container>/dispNNNN` dataset behind, and so does every removed qube (`<container>/<name>`). Backups leave `<container>/.exported/<vid>` the same way. The fix destroys these parent datasets once they are empty, with a non-recursive `zfs destroy`.

This is the second version of this proof. The first version (tracker commit `248e3967`) covered commit `c6023498`, whose new test `test_031` failed in its own setup, so the PR was held before posting. This version covers commit `6297f849`: `qubes/storage/zfs.py` is unchanged, the tests are corrected, and the real-ZFS suite `TC_10_ZFSPool` was run before and after.

## Commit tested

- Branch `fix/zfs-remove-empty-parent`, commit `6297f84978534a9072d7a5d750088f3c4a774cbf` (tree `64606fe648665b17d4f2f0420875c02247ce77b0`), parent `origin/main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`. Unsigned here; the PR commit is this tree, signed (compare the tree hash, which signing does not change).
- `qubes/storage/zfs.py` is byte-identical to the one in `c6023498`, which the live runs in section 2 used (`git diff c6023498 6297f849 -- qubes/storage/zfs.py` is empty).
- Test changes against `c6023498`: `test_031` now gives its `snap_on_start` root a source volume that belongs to another VM, as a template does; `test_012` checks that `export_end()` removes `.exported/<vid>`; the new `test_032` covers the cache update in `clone_snapshot_to_volume_async()`; the 90-line fake-`zfs` test in `TC_01` was dropped because `TC_10` now tests the same behaviour on a real pool. The one thing it checked that `TC_10` does not is the guard that skips the pool container itself, which no current caller passes.
- Cherry-picks cleanly onto `origin/release4.3` `d092db8b`, and `TC_10_ZFSPool` passes there too (`951bde70`, `tc10-release4.3-cherry-pick.log`).

## 1. `TC_10_ZFSPool` on a real ZFS pool

`TC_10_ZFSPool` is the real-ZFS suite in `qubes/tests/storage_zfs.py`; core-admin's CI job `checks:tests` installs OpenZFS and runs it through `./run-tests`. It ran here with the environment `run-tests` sets up (`setup.py egg_info --egg-base test-packages`, `PYTHONPATH=test-packages:../qubes-core-qrexec`, `QUBES_TEST=1`), on the real zpool `testpool` that the test fixture creates on a sparse file and destroys afterwards.

Environment: Ubuntu 24.04.5 LTS, kernel `7.0.0-1021-aws`, OpenZFS userland `2.2.2-0ubuntu9.5` with kernel module `2.4.1-1ubuntu5.1`, Python 3.12.3, pytest 7.4.4, `qubes-core-qrexec` main `af10573` on `PYTHONPATH`, boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`. KSM was on on this host; these tests only check which datasets exist, so it does not affect them.

| Run | Result | Log |
|---|---|---|
| Unmodified `main` `d6f47cb4` (21 tests) | 21 passed | `tc10-main-baseline.log` |
| `main`'s `zfs.py` with this commit's tests (24 tests) | 4 failed (`test_010`, `test_012`, `test_030`, `test_031`), 20 passed | `tc10-before-9855.log` |
| This commit | 24 passed | `tc10-after-9855.log` |
| This commit, all of `storage_zfs.py` (`TC_01` + `TC_10`) | 33 passed | `storage-zfs-all-after-9855.log` |
| `release4.3` + cherry-pick | 24 passed | `tc10-release4.3-cherry-pick.log` |

In the "before" run every failure is the dataset that should be gone:

```
FAILED test_010_create_remove_saveonstop: testpool/vms/test-inst-appvm exists when it should not
FAILED test_012_export_import: testpool/vms/.exported/testpool_vms_test-inst-appvm_root exists when it should not
FAILED test_030_remove_cleans_parent_dataset: testpool/vms/test-inst-appvm exists when it should not
FAILED test_031_remove_after_stop_cleans_dispvm_parent: testpool/vms/test-inst-disp exists when it should not
```

Each part of the fix has a test that fails without it. Scratch mutants, not committed (`mutants-9855.log`):

| Part removed from the fix | Tests that fail |
|---|---|
| parent cleanup in `ZFSVolume.remove()` | `test_010`, `test_030`, `test_031` |
| parent cleanup in `ZFSVolume.export_end()` | `test_012` |
| `_ack_exists_nl(dest)` in `clone_snapshot_to_volume_async()` | `test_032` |

`test_032` passes on `main` too: it guards the fix itself. Without the cache line, `remove()` skips an export that was never ended (an interrupted backup) once `export_end()` has removed `.exported/<vid>` earlier, and the export's clone stays behind with the volume's data (`mutant-M3-unfinished-export.log` lists the pool after `remove()` with and without the line).

Lint (`lint-9855.log`): black 26.12.0 `-l80 --check` is clean; pylint 4.2.0 with the repo's `.pylintrc` rates both files 10.00/10; mypy 2.4.1 reports no error in `zfs.py` (it reports one error in `qubes/vm/dispvm.py:773`, which it also reports on unmodified `main`).

## 2. Live end to end on Qubes OS 4.3.2

These runs come from the first version of this proof and are unchanged; the `zfs.py` they ran is the one in this commit.

- Nested Qubes OS 4.3.2 lab, KSM on at L0. Timing is not claimed; the runs check dataset lifecycle and data persistence.
- dom0 boot_id `aee693a0-2753-4b96-8692-e8e67314f7e2`, kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, OpenZFS `2.4.5-1` built for the dom0 kernel.
- Before: `qubes-core-dom0-4.3.55-1.fc41` built from stock `release4.3`. After: `qubes-core-dom0-4.3.55-2.if7.fc41`, the same build with `c6023498` cherry-picked (`30dc971e` on `d092db8b`).

| Check on `testpool/vms` | Stock `4.3.55-1.fc41` | Patched `4.3.55-2.if7.fc41` |
|---|---|---|
| 2 disposables run and closed (`qvm-ls` shows 0 `disp*`) | 2 empty datasets left: `disp3646`, `disp7347` | none left |
| AppVM `e2e-if7-app` created and removed | `testpool/vms/e2e-if7-app` left behind | removed (the patched run also checked that its private data survived a restart first) |
| Disposable template `e2e-if7-dvm` removed | `testpool/vms/e2e-if7-dvm` left behind | removed |
| VM parent with a manual `@user-keep` snapshot, `qvm-remove` | not run | volume removed; parent and `@user-keep` kept |
| `qvm-backup` (`export()` + `export_end()`) | not run live (`TC_10` `test_012` above shows `main` leaving `.exported/<vid>`) | `.exported/<vid>` removed |

Regression: on the default LVM thin pool (`vm-pool`), creating, running (`LVM_APPVM_OK`), shutting down and removing an AppVM worked with the patched package (`regression-9855.log`).

## Not covered

- The live runs used a nested Qubes OS 4.3.2 lab with the `release4.3` RPM, not bare metal or an R4.4 `main` dom0. They were not repeated for `6297f849` because only tests changed.
- `TC_10_ZFSPool` ran on Ubuntu 24.04 with OpenZFS 2.2.2 userland and the 2.4.1 kernel module; CI runs it on Fedora with OpenZFS 2.4.5.
- The interrupted-backup case (`test_032`) and the stock `export_end()` behaviour were checked in `TC_10` only, not live.

## Raw files

- `tc10-main-baseline.log`: `TC_10_ZFSPool` on unmodified `main`
- `tc10-before-9855.log`: `main`'s `zfs.py` with this commit's tests
- `tc10-after-9855.log`: this commit
- `storage-zfs-all-after-9855.log`: all of `storage_zfs.py` with this commit
- `tc10-release4.3-cherry-pick.log`: cherry-pick onto `release4.3` and `TC_10_ZFSPool` there
- `mutants-9855.log`: the three scratch mutants
- `mutant-M3-unfinished-export.log`: pool listing for the interrupted-backup case, with and without the cache line
- `lint-9855.log`: black, pylint and mypy
- `before-9855.log`, `after-9855.log`, `export-9855.log`, `regression-9855.log`: the live Qubes OS 4.3.2 runs
- `qubes-core-admin-9855.patch`: `git format-patch` of `6297f849` against `main`
