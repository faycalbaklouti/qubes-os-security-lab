# End-to-end proof: `QubesOS/qubes-core-admin` fix for `QubesOS/qubes-issues#9855`

Fixes ZFS storage leaving behind empty `<container>/<vm_name>` parent datasets whenever disposable VMs finish or regular VMs are removed (and cleans empty per-volume `.exported/<vid>` parent datasets on `export_end()`).

## Commit tested

- Target PR branch (`main`): `fix/zfs-remove-empty-parent`
  - Commit (unsigned, ready for judge signing): `c6023498d2549693013c2be06d1efab12886f2f5`
  - Base (`origin/main`): `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`
- Live-tested Qubes 4.3.2 RPM backport (`release4.3`):
  - Clean cherry-pick commit: `30dc971e6c7e107283943228027a47a7f74f92f5` on `origin/release4.3` (`d092db8bd99f77b08eefa6e63e39b3313c26db34`)

## Environment

- Nested Qubes OS 4.3.2 lab (`KSM on at L0`, `mem-merge=on`). Timing is not claimed; this proof verifies dataset lifecycle and persistence.
- dom0 `boot_id`: `aee693a0-2753-4b96-8692-e8e67314f7e2`
- dom0 kernel: `6.18.64-1.qubes.fc41.x86_64`
- Xen: `4.19.6`
- OpenZFS built for dom0 kernel: `zfs-2.4.5-1`, `zfs-kmod-2.4.5-1`
- Before package: `qubes-core-dom0-4.3.55-1.fc41.noarch` (built from stock `origin/release4.3`)
- After package: `qubes-core-dom0-4.3.55-2.if7.fc41.noarch` (built from `release4.3` + cherry-pick `30dc971e`)

## Scenario

1. Register Qubes ZFS pool `test-zfs` (`container=testpool/vms`) on a 20 GiB loopback zpool and set `default_pool=test-zfs`.
2. Create disposable template `e2e-if7-dvm` on `test-zfs`, run two real disposables (`qvm-run --pass-io --dispvm=e2e-if7-dvm -- echo ...`), wait for cleanup, and inspect `qvm-ls` and `zfs list -t all -r testpool`.
3. Create, boot, verify private-volume persistence across restart, and remove an AppVM (`e2e-if7-app`) on `test-zfs`.
4. Verify non-recursive safety: take a manual snapshot `testpool/vms/e2e-if7-snap@user-keep` on a VM parent dataset, remove the VM with `qvm-remove -f`, and confirm the user snapshot and parent dataset are preserved while the VM zvol is removed.
5. Verify `export()`/`export_end()` cleanup via `qvm-backup` of `e2e-if7-bak` on `test-zfs`.
6. Verify default LVM thin pool (`vm-pool`) regression with an AppVM create, start, shutdown, and remove.

## Before / After

| Check on `testpool/vms` | Stock `qubes-core-dom0-4.3.55-1.fc41` | Patched `qubes-core-dom0-4.3.55-2.if7.fc41` |
|---|---|---|
| 2 disposables run and closed (`qvm-ls` shows 0 `disp*`) | 2 leaked datasets: `testpool/vms/disp3646`, `testpool/vms/disp7347` | 0 leaked `disp*` datasets |
| AppVM `e2e-if7-app` created and removed | `testpool/vms/e2e-if7-app` left behind | `testpool/vms/e2e-if7-app` removed; private data persisted across restart before removal |
| Disposable template `e2e-if7-dvm` removed | `testpool/vms/e2e-if7-dvm` left behind (4 leaked datasets total) | `testpool/vms/e2e-if7-dvm` removed (0 leaked VM datasets) |
| Parent dataset with manual `@user-keep` snapshot on `qvm-remove` | n/a | zvol removed; `testpool/vms/e2e-if7-snap` and `@user-keep` preserved |
| `qvm-backup` on ZFS (`export()` + `export_end()`) | leaves `.exported/<vid>` dataset behind | `.exported/<vid>` removed cleanly |

## Regression and unit tests

- Default LVM thin pool (`vm-pool`) AppVM create, run (`LVM_APPVM_OK`), shutdown, and remove succeeded (`regression-9855.log`).
- Unit tests (Fedora 41, Python 3.13.9): `TC_01_ZFSPool_solidstate` 10/10 passed (including `test_remove_empty_dataset_async`, which verifies parent cleanup, root-boundary protection, child preservation, and `clone -p` cache update), `pylint 3.3.7` rated `10.00/10`, `mypy 1.16.0` reported 0 issues, and `black --line-length 80 --check` passed (`unit-9855.log`). Note: `test_remove_empty_dataset_async` calls the new helper directly, while the behavioral proof on stock vs patched is the live dom0 run (`before-9855.log` vs `after-9855.log`) and the added `TC_10_ZFSPool` tests (`test_010`, `test_030`, `test_031`).

## Not covered

- `TC_10_ZFSPool` (`qubes/tests/storage_zfs.py`) requires 32 GiB free in `/var/tmp` and was not executed directly inside the 20 GiB nested dom0 root disk; its behaviors (`remove()` after `stop()`, multi-volume removal, and `export_end()`) were exercised live through `qubesd` instead.
- Tested on a nested Qubes 4.3.2 lab (`release4.3` RPM) rather than bare metal or an R4.4 `main` dom0 install.

## Raw files

- `before-9855.log` — stock `4.3.55-1.fc41` live run showing leaked `disp*` and AppVM datasets
- `after-9855.log` — patched `4.3.55-2.if7.fc41` live run showing zero leaked datasets, persistence, and snapshot safety
- `export-9855.log` — live `qvm-backup` ZFS `export()`/`export_end()` check
- `regression-9855.log` — default LVM thin pool regression
- `unit-9855.log` — `pytest`, `pylint`, `mypy`, and `black` output
- `qubes-core-admin-9855.patch` — exact `git format-patch` against `origin/main`
