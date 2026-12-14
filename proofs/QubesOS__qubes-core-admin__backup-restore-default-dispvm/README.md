# End-to-end proof: `ext/backup_restore`: restrict restored `default_dispvm`

## Security grounds

An attacker who controls an untrusted Qubes backup archive (or compromises the paranoid-restore DisposableVM while parsing it) can point a restored qube's `default_dispvm` at any existing host disposable template not included in the backup. That crosses the `--paranoid-mode` isolation boundary between an untrusted restored qube and existing host disposable templates: when the user later starts the restored qube, default `90-default.policy` (`qubes.VMShell * @anyvm @dispvm allow`) lets it launch a disposable from that host template without prompting and read everything on its private volume.

Precondition: the user restores an untrusted backup with `qvm-backup-restore --paranoid-mode`, has another disposable template on the host holding sensitive data on its private volume, and later starts the restored qube. Priority is rated `[sec:low]` because paranoid backup restore is an uncommon feature in practice and requires those three conditions together.

## Environment and versions

- Live host: bare-metal Qubes OS 4.3.2 (R4.3), KSM off (`DOM0_KSM=0`), `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`
- Kernel / Xen: `Linux 6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6` (`xen-hypervisor-4.19.6-7.fc41.x86_64`)
- Shipped dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`
- Global prefs during live test: `default_dispvm=default-dvm`; throwaway management disposable template cloned from `fedora-44-xfce` with native `qubes-core-admin-client-4.3.36-1.fc44.noarch` and `scrypt-1.3.3-1.fc44.x86_64`
- Upstream base tested: `QubesOS/qubes-core-admin` `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` (commit `2aed63d5ae62647fccd93cf0c4832267ccd3e08b`, cherry-picks cleanly onto `release4.3` `d092db8bd99f77b08eefa6e63e39b3313c26db34`)
- File hashes:
  - Stock `qubes/ext/backup_restore.py`: `c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25`
  - Patched `qubes/ext/backup_restore.py` (byte-for-byte identical to commit `2aed63d5`): `6af925ac9a77b478f0be0f7fc1902c6802a1ce676e36d8d7751fd880c5235afd`

## Three-arm bare-metal result

A host disposable template (`e2e-u23v-priv-dvm`, not in the backup and not `app.default_dispvm`) stores `U23V-HOST-DVM-SECRET-9f3a7c2e` in `/home/user/host-dvm-secret.txt`. Backup `qubes-backup-2026-12-14T063444` contains only `e2e-u23v-src-bk` (`netvm=None`, `default_dispvm=e2e-u23v-priv-dvm`), whose `/rw/config/rc.local` calls `qrexec-client-vm @dispvm qubes.VMShell` on boot to read `/home/user/host-dvm-secret.txt`.

| Arm | `qubes/ext/backup_restore.py` | Paranoid restore outcome | Restored `default_dispvm` | Booting offline restored qube (`@dispvm` `qubes.VMShell`) | Log |
|---|---|---|---|---|---|
| 1. Baseline (stock) | stock `4.3.53` (`c02ffb93...`) | exit `0`, no property error | `e2e-u23v-priv-dvm` (`-`) | `EXIT=0`, launched `disp8670`, read `U23V-HOST-DVM-SECRET-9f3a7c2e` | `bm-arm1-stock.log` |
| 2. Patched | commit `2aed63d5` (`6af925ac...`) | exit `0`, `Failed to access 'default_dispvm' property` | `default-dvm` (`D`, host default) | `EXIT=1`, launched `disp1695` from `default-dvm`, `No such file or directory` | `bm-arms23-patched-reverted.log` |
| 3. Reverted (stock) | stock restored (`c02ffb93...`) | exit `0`, no property error | `e2e-u23v-priv-dvm` (`-`) | `EXIT=0`, launched `disp7716`, read `U23V-HOST-DVM-SECRET-9f3a7c2e` | `bm-arms23-patched-reverted.log` |

## Must-keep-working regressions (verified live in Arm 2 with fix installed)

1. Paranoid restore of a backup containing both a disposable template (`e2e-u23v-bkdvm`) and an AppVM (`e2e-u23v-bk2`) whose `default_dispvm` points to `e2e-u23v-bkdvm`: exit `0`, zero property errors, `e2e-u23v-bk2` kept `default_dispvm=e2e-u23v-bkdvm` and `e2e-u23v-bkdvm` kept `template_for_dispvms=True` (`bm-arms23-patched-reverted.log`).
2. Normal non-paranoid `dom0` `qvm-backup-restore` of the same backup archive: exit `0`, `e2e-u23v-src-bk` kept `default_dispvm=e2e-u23v-priv-dvm` (`bm-arms23-patched-reverted.log`).
3. `dom0` `qvm-prefs` clearing and setting `default_dispvm`: both succeeded (`bm-arms23-patched-reverted.log`).

## Three-arm unit tests and linters (`main` `e4f81ba1`)

- Unit test (`python3 -B -m pytest -v qubes/tests/ext_backup_restore.py`, log `unit-3arm.log`):
  - Arm 1 (baseline + new test): FAIL (`1 failed, 2 passed` on `test_000_restore_dvm_cannot_use_existing_dvm`)
  - Arm 2 (patched commit `2aed63d5`): PASS (`3 passed`, covering existing dvm denial, in-backup dvm allowed, empty clear allowed, unknown dvm `QubesPropertyValueError`, and `dom0`/`test-mgmt` callers unaffected)
  - Arm 3 (reverted): FAIL (`1 failed, 2 passed`)
- `black -l 80 --check qubes/ext/backup_restore.py qubes/tests/ext_backup_restore.py`: pass (0 changes)
- `pylint qubes/ext/backup_restore.py qubes/tests/ext_backup_restore.py`: `10.00/10`
- `mypy --ignore-missing-imports qubes/ext/backup_restore.py`: `Success: no issues found in 1 source file`

## Untested scope and notes

- On the headless bare-metal host (no `qvm-start-daemon` attached to `:0`), the live runs wrapped shipped `RestoreInDisposableVM` only to run inner `qvm-backup-restore` via `/bin/sh -c` instead of `xterm` and skip `qubes.WaitForSession`; `qubesd`, `85-admin-backup-restore.policy`, `disp-backup-restore`, and the shipped inner `qvm-backup-restore` ran unmodified.
- Live tests swapped `qubes/ext/backup_restore.py` directly on shipped `qubes-core-dom0-4.3.53-1.fc41` rather than rebuilding a full `qubes-core-dom0` RPM; stock and patched SHA-256 hashes were verified on disk before, during, and after revert.

## Files

- `bm-arm1-stock.log`: live bare-metal Arm 1 (stock) trace
- `bm-arms23-patched-reverted.log`: live bare-metal Arm 2 (patched + 3 regressions) and Arm 3 (reverted) trace
- `unit-3arm.log`: three-arm unit test output on `main` `e4f81ba1`
- `0001-ext-backup_restore-restrict-restored-default_dispvm.patch`: commit `2aed63d5` patch
