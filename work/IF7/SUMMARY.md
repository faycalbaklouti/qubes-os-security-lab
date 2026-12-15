# Lane IF7 Summary — User-Reported Storage, Backup & Disposable Fixes

Status: `done` (2 fully proven fixes queued for judge review; nothing posted directly; private lab `if7` destroyed and build host cleaned up).

## Triage Summary

Full candidate table: `/srv/qubes-lab/runs/completion-20261212/IF7/triage.md` (33 issues evaluated across all open `C: core`, `C: storage`, `affects-4.3`, `diagnosed`, `help wanted`, and targeted backup/pool/volume/disposable searches).

- Claimed under `flock` in `/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt`:
  - `QubesOS/qubes-issues#8188` (`qubes-core-admin-client`)
  - `QubesOS/qubes-issues#9855` (`qubes-core-admin`)

## Delivered Fixes

### 1. `QubesOS/qubes-issues#8188` — `qvm-pool ls` crashes if it can't get info about some pool
- Repository & branch: `QubesOS/qubes-core-admin-client`, branch `fix/qvm-pool-list-broken-pool` (unsigned commit `9b69c4a87e8c6e67a9458ead79a72936c1f6daa2` on `origin/main` `9bd168a0`, clean cherry-pick `1100e85a` on `origin/release4.3` `57a4b6c6`).
- Change: catch `qubesadmin.exc.QubesException` per pool in `qvm_pool.list_pools()` and `qvm_pool_legacy.list_pools()`, print a warning to stderr, show `(error)` in the `DRIVER` column, and continue listing working pools (`artifacts/qubes-core-admin-client-8188.patch`, `artifacts/qubes-core-admin-client-8188.bundle`).
- Live E2E proof (nested Qubes OS 4.3.2 lab, KSM on at L0, dom0 `boot_id` `aee693a0-2753-4b96-8692-e8e67314f7e2`, kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, OpenZFS `2.4.5-1`, exported `testpool`):
  - Before (`4.3.36-1.fc41`, `logs/before-8188.log`): `qvm-pool ls` exited `1` with `qvm-pool: error: cannot open 'testpool': no such pool` and empty stdout; `qvm-pool -l` exited `1` with an unhandled `StoragePoolException` traceback.
  - After (`4.3.36-2.if7.fc41`, `logs/after-8188.log`): `qvm-pool ls`, `qvm-pool`, and `qvm-pool -l` all exited `0`, listed `varlibqubes`, `linux-kernel`, `vm-pool`, and `test-zfs (error)`, and printed `Warning: cannot get info about pool 'test-zfs': cannot open 'testpool': no such pool` on stderr; `qvm-pool info test-zfs` still exited `1`.
  - Regression (`logs/regression-8188.log`): re-imported `testpool` listed cleanly as `zfs`; `drivers`, `info`, `add`, `set`, and `remove` on a scratch `file` pool all exited `0`.
  - Unit & lint (`logs/unit-8188.log`): 3 new tests fail on `origin/main`, 19/19 pass with fix, `pylint 3.3.7` `10.00/10`.
- Tracker proof permalink: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/53b2c82c1f2e1a5d794d982df1306438c1477d4a/proofs/QubesOS__qubes-core-admin-client__qvm-pool-list-broken-pool/README.md
- Planned PR & judge-queue manifest:
  - `/srv/qubes-lab/runs/completion-20261212/IF7/planned/pr-8188-title.txt`
  - `/srv/qubes-lab/runs/completion-20261212/IF7/planned/pr-8188-body.md`
  - `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF7-8188-pr.json`

### 2. `QubesOS/qubes-issues#9855` — ZFS volumes/datasets for disposable VMs never get destroyed
- Repository & branch: `QubesOS/qubes-core-admin`, branch `fix/zfs-remove-empty-parent` (unsigned commit `c6023498d2549693013c2be06d1efab12886f2f5` on `origin/main` `d6f47cb4`, clean cherry-pick `30dc971e` on `origin/release4.3` `d092db8b`).
- Change: add `DatasetHasChildren`, `ZFSPropertyCache.has_existing_child()`, and `ZFSAccessor.remove_empty_dataset_async()` (non-recursive `zfs destroy` strictly inside `self.root`), update cache via `_ack_exists_nl(dest)` in `clone_snapshot_to_volume_async()`, and call `remove_empty_dataset_async()` from `ZFSVolume.remove()` and `ZFSVolume.export_end()` (`artifacts/qubes-core-admin-9855.patch`, `artifacts/qubes-core-admin-9855.bundle`).
- Live E2E proof (same nested Qubes OS 4.3.2 lab, KSM on at L0, OpenZFS `2.4.5-1`):
  - Before (stock `qubes-core-dom0-4.3.55-1.fc41`, `logs/before-9855.log`): 2 disposables + AppVM/dvm removal left 4 orphaned datasets (`testpool/vms/disp3646`, `disp7347`, `e2e-if7-app`, `e2e-if7-dvm`) in `zfs list` while `qvm-ls` showed `0` disposables.
  - After (patched `qubes-core-dom0-4.3.55-2.if7.fc41`, `logs/after-9855.log`, `logs/export-9855.log`): 2 disposables left `0` `disp*` datasets; AppVM persisted `ZFS_PERSIST_OK` across restart and removed its parent dataset on `qvm-remove`; manual `@user-keep` snapshot on a VM parent dataset was preserved while the VM zvol was removed; `qvm-backup` cleaned up its `.exported/<vid>` parent on `export_end()`; removing `e2e-if7-dvm` and `e2e-if7-bak` left zero VM datasets in `testpool/vms`.
  - Regression (`logs/regression-9855.log`): default LVM thin pool (`vm-pool`) AppVM create/run (`LVM_APPVM_OK`)/shutdown/remove exited `0`.
  - Unit & lint (`logs/unit-9855.log`): `TC_01_ZFSPool_solidstate` 10/10 passed, `pylint 3.3.7` `10.00/10`, `mypy 1.16.0` 0 issues, `black --line-length 80 --check` clean.
- Tracker proof permalink: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/248e3967a686d7e67e92f105fa9bb1c265259f02/proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent/README.md
- Planned PR & judge-queue manifest:
  - `/srv/qubes-lab/runs/completion-20261212/IF7/planned/pr-9855-title.txt`
  - `/srv/qubes-lab/runs/completion-20261212/IF7/planned/pr-9855-body.md`
  - `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF7-9855-pr.json`

## Cleanup & Open Items

- Private nested lab `if7` on `aws3` (QEMU PID `1626818`) killed and `/srv/e2e/if7` removed; verified no `qubes-if7` process or directory remains.
- Temporary build directory `/var/tmp/if7-work` and image `localhost/if7-fc41:latest` removed on `aws2`.
- Open for judge workers: review, sign (`C639016166787AC6`), push fork branches, and open the two PRs queued in `JUDGE-QUEUE/items/IF7-8188-pr.json` and `IF7-9855-pr.json`.
