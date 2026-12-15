# End-to-end proof: `ext/backup_restore`: restrict restored `default_dispvm`

> **Status, 14 December 2026:** We closed [QubesOS/qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414) and [QubesOS/qubes-core-admin#1033](https://github.com/QubesOS/qubes-core-admin/pull/1033). We withdraw this report and no longer count it as a bug or a security issue. marmarek [answered on the issue](https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602): "I'd say currently it works as intended." He also asked HW42 for an opinion, and HW42 had not answered when we closed both items. ben-grande [answered on the PR](https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009) that a disposable template's private volume shouldn't hold secrets, because it can be the base of multiple disposables. He added that if such a volume does hold secrets, they can be exposed without a restore in paranoid mode too. We accept both answers.
>
> We had assumed that a restore in paranoid mode must not let a restored qube use a non-default disposable template that is already on the system. The `qvm-backup-restore` manual page has no such rule. We also withdraw two passages below: the "Security grounds and priority" section and the item about [QubesOS/qubes-core-admin#1026](https://github.com/QubesOS/qubes-core-admin/pull/1026) under "Scope notes". The test results below stay as a record of what we ran and observed.

Posted commit: `90386348bde9aaaff53fabd5f11452039dc172c1` on `QubesOS/qubes-core-admin` `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` (tree `b8df7b0cf0f7319a8b105bbbc6aa5d6249ff4a86`). It is the tested commit `2aed63d5` plus one line in `rpm_spec/core-dom0.spec.in` that adds the new test module to the RPM file list, and `Fixes QubesOS/qubes-issues#11414` in the message. It cherry-picks cleanly onto `release4.3` `d092db8bd99f77b08eefa6e63e39b3313c26db34`.

## Security grounds and priority

Paranoid mode is for backups you don't trust. Whoever crafted the backup (or code that compromises the restore DisposableVM while it parses the backup) decides which properties the restore DisposableVM sets on the restored qubes. `85-admin-backup-restore.policy` lets it set `default_dispvm`, and qubesd accepted any existing disposable template. When the user later starts the restored qube, `qubes.VMShell * @anyvm @dispvm allow` in `90-default.policy` lets it start a disposable of that template without a prompt and read the template's private volume.

Preconditions: the user restores such a backup with `--paranoid-mode`, has a disposable template other than the global default holding data on its private volume, and starts the restored qube. Any qube can already use the global default disposable template, so only the other templates are exposed. Priority `[sec:low]`, because paranoid restore is rarely used and all of these have to come together.

## Environment and versions

- Live host: bare-metal Qubes OS 4.3.2 (R4.3), `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM memory deduplication off in dom0, logged as `DOM0_KSM=0`
- Kernel / Xen: `Linux 6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6` (`xen-hypervisor-4.19.6-7.fc41.x86_64`)
- Shipped dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`
- Global `default_dispvm=default-dvm`; throwaway management disposable template cloned from `fedora-44-xfce` with `qubes-core-admin-client-4.3.36-1.fc44.noarch` and `scrypt-1.3.3-1.fc44.x86_64`
- File hashes:
  - Stock `qubes/ext/backup_restore.py`: `c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25`
  - Patched `qubes/ext/backup_restore.py` (the file in the posted commit): `6af925ac9a77b478f0be0f7fc1902c6802a1ce676e36d8d7751fd880c5235afd`

## Bare-metal result

An existing disposable template holds `U23V-HOST-DVM-SECRET-9f3a7c2e` in `/home/user/host-dvm-secret.txt`. It is not in the backup and is not the global default. The backup holds only one qube, which has no net qube and whose `default_dispvm` is that disposable template. The qube's `/rw/config/rc.local` runs `qrexec-client-vm @dispvm qubes.VMShell` at boot to read that file. The logs show the test qubes under their own names, and this page names them by role.

| Arm | `qubes/ext/backup_restore.py` | Paranoid restore | Restored `default_dispvm` | Restored qube at boot | Log |
|---|---|---|---|---|---|
| 1. stock | `c02ffb93` | exit 0 | the existing disposable template | `disp8670` read `U23V-HOST-DVM-SECRET-9f3a7c2e` | `bm-arm1-stock.log` |
| 2. patched | `6af925ac` | exit 0, `Failed to access 'default_dispvm' property` | `default-dvm` (the default) | `disp1695`: `No such file or directory` | `bm-arms23-patched-reverted.log` |
| 3. reverted | `c02ffb93` | exit 0 | the existing disposable template | `disp7716` read `U23V-HOST-DVM-SECRET-9f3a7c2e` | `bm-arms23-patched-reverted.log` |

## Kept working with the change (Arm 2)

1. Paranoid restore of a backup holding a disposable template and a qube whose `default_dispvm` is that template: exit 0, no property errors, `default_dispvm` kept.
2. Restore of the first backup from dom0 without `--paranoid-mode`: exit 0, `default_dispvm` kept (the existing disposable template).
3. Clearing and setting `default_dispvm` with `qvm-prefs` in dom0.

## Side effect

A backup restored with `--paranoid-mode` no longer keeps a `default_dispvm` that names a disposable template already on the system: the restore logs `Error setting <qube>.default_dispvm ...` (as in Arm 2) and the qube uses the default until it is set again. Restores without `--paranoid-mode` keep it (item 2 above).

## RPM build of the posted tree

`rpmbuild -bb` of `rpm_spec/core-dom0.spec.in` in a Fedora 41 container with the `qubes-core-dom0` build dependencies (the method used for the earlier core-dom0 proofs in this tracker), from `git archive` of each commit:

- Tested commit `2aed63d5` (without the spec line): fails with `Installed (but unpackaged) file(s) found: /usr/lib/python3.13/site-packages/qubes/tests/ext_backup_restore.py` (`rpm-build-without-spec-line.txt`).
- Tree `b8df7b0c` (the posted commit): builds `qubes-core-dom0-4.4.1-1.f01spec.fc41.noarch.rpm`, whose `qubes/ext/backup_restore.py` digest is `6af925ac...`, the file used in the live arms, and which contains `qubes/tests/ext_backup_restore.py` (`rpm-build-with-spec-line.txt`).

## Unit tests and linters (`main` `e4f81ba1`)

`python3 -B -m pytest -v qubes/tests/ext_backup_restore.py` (log `unit-3arm.log`): without the change `test_000_restore_dvm_cannot_use_existing_dvm` fails (1 failed, 2 passed), with it 3 passed, after the revert 1 failed and 2 passed. `black -l 80 --check`, `pylint` (10.00/10) and `mypy` are clean.

## Scope notes

- The test machine has no GUI session, so the test wrapper started the inner `qvm-backup-restore` with `/bin/sh -c` instead of `xterm` and skipped `qubes.WaitForSession`; qubesd, the policy, the restore DisposableVM and the inner `qvm-backup-restore` ran unmodified.
- The live arms swapped `qubes/ext/backup_restore.py` in the installed `qubes-core-dom0-4.3.53-1.fc41` (hashes checked before, during and after the revert); the RPM above shows the packaged file is the same.
- The open QubesOS/qubes-core-admin#1026 (same author) adds `admin.vm.Create.DispVM` for the restore DisposableVM. As written, that would let it create a named disposable of any existing disposable template, the same exposure through another call, so #1026 needs the same limit before it can be merged.

## Files

- `bm-arm1-stock.log`: live bare-metal Arm 1 (stock)
- `bm-arms23-patched-reverted.log`: live bare-metal Arm 2 (patched, with the 3 checks above) and Arm 3 (reverted)
- `unit-3arm.log`: unit test output without the change, with it and after the revert, on `main` `e4f81ba1`
- `rpm-build-without-spec-line.txt`, `rpm-build-with-spec-line.txt`: the RPM builds above
- `0001-ext-backup_restore-restrict-restored-default_dispvm.patch`: the posted commit

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Gemini 4 Neon and Claude Fable 5.2, review by Claude Opus 5.5, text by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, status note and record edits by Claude Fable 5.2, review of both by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.
