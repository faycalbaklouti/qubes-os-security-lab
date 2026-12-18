# Withdrawn: default_dispvm of qubes restored in paranoid mode (QubesOS/qubes-core-admin#1033)

This report is withdrawn, and the audit no longer counts the behaviour as a bug or a security issue. On 14 Dec 2026 its issue, [QubesOS/qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414), was closed as not planned, and its pull request, [QubesOS/qubes-core-admin#1033](https://github.com/QubesOS/qubes-core-admin/pull/1033), was closed without a merge.

marmarek [answered on the issue](https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602): "I'd say currently it works as intended." He also asked HW42, who had not replied when both items closed. ben-grande [answered on the PR](https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009) that "A disposable template private volume shouldn't hold any secrets as it can be the base of multiple disposables". He added that if such a volume holds secrets anyway, they can be exposed without a restore in paranoid mode too. Both answers are accepted.

The report assumed that a restore in paranoid mode must not let a restored qube use a non-default disposable template that is already on the system. The manual page of `qvm-backup-restore` has no such rule. The results below document what ran and what it showed.

## What the test showed

A disposable template on the system held `U23V-HOST-DVM-SECRET-9f3a7c2e` in `/home/user/host-dvm-secret.txt`. It was not in the backup and was not the global default. The backup held one qube, without a net qube, whose `default_dispvm` named that disposable template. At boot, the `/rw/config/rc.local` of that qube ran `qrexec-client-vm @dispvm qubes.VMShell` to read the file.

The paranoid restore exited 0 in all three runs:

| Run | Restored default_dispvm | The restored qube at boot |
|---|---|---|
| 1. stock | the existing disposable template | `disp8670` read the secret |
| 2. patched | `default-dvm`, the default | `disp1695` found no file |
| 3. reverted | the existing disposable template | `disp7716` read the secret |

The secret that runs 1 and 3 read is the marker `U23V-HOST-DVM-SECRET-9f3a7c2e`. In run 2 the restore printed `Failed to access 'default_dispvm' property`, and the qube kept the default. Its disposable got `No such file or directory`.

Runs 1 and 3 ran the stock `qubes/ext/backup_restore.py`, whose hash starts with `c02ffb93`. Run 2 ran the patched one, `6af925ac`. Run 1 is in [bm-arm1-stock.log](bm-arm1-stock.log), runs 2 and 3 in [bm-arms23-patched-reverted.log](bm-arms23-patched-reverted.log). The logs use qube names starting with `e2e-`. This page uses their roles.

These still worked in run 2:

1. A paranoid restore of a backup that holds a disposable template and a qube whose `default_dispvm` is that template: exit 0, no property errors, `default_dispvm` kept.
2. A restore of the first backup from dom0 without `--paranoid-mode`: exit 0, `default_dispvm` kept, the existing disposable template.
3. Clearing and setting `default_dispvm` with `qvm-prefs` in dom0.

The side effect of the change: a backup restored with `--paranoid-mode` no longer kept a `default_dispvm` that names a disposable template already on the system. The restore logged `Error setting <qube>.default_dispvm ...`, as in run 2, and the qube used the default until it was set again. Restores without `--paranoid-mode` kept it, as item 2 shows.

<details><summary>The security grounds and priority that the report gave, now withdrawn</summary>

Paranoid mode is for backups you don't trust. Whoever crafted the backup (or code that compromises the restore DisposableVM while it parses the backup) decides which properties the restore DisposableVM sets on the restored qubes. `85-admin-backup-restore.policy` lets it set `default_dispvm`, and qubesd accepted any existing disposable template. When the user later starts the restored qube, `qubes.VMShell * @anyvm @dispvm allow` in `90-default.policy` lets it start a disposable of that template without a prompt and read the template's private volume.

Preconditions: the user restores such a backup with `--paranoid-mode`, has a disposable template other than the global default holding data on its private volume, and starts the restored qube. Any qube can already use the global default disposable template, so only the other templates are exposed. Priority `[sec:low]`, because paranoid restore is rarely used and all of these have to come together.

</details>

## What was tested

- Posted commit: `90386348bde9aaaff53fabd5f11452039dc172c1` on `QubesOS/qubes-core-admin`
- Base: `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`
- Tree: `b8df7b0cf0f7319a8b105bbbc6aa5d6249ff4a86`

The posted commit is the tested commit `2aed63d5` plus two things. One line in the RPM spec adds the new test module to the RPM file list, and the message gained `Fixes QubesOS/qubes-issues#11414`. It cherry-picks cleanly onto `release4.3` `d092db8bd99f77b08eefa6e63e39b3313c26db34`.

- Machine: bare-metal Qubes OS 4.3.2 (R4.3), `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- KSM: off in dom0 (`DOM0_KSM=0`). Nothing in this test depends on timing or memory.
- Kernel: `Linux 6.18.64-1.qubes.fc41.x86_64`. Xen: `4.19.6` (`xen-hypervisor-4.19.6-7.fc41.x86_64`).
- Shipped dom0 packages:
  - `qubes-core-dom0-4.3.53-1.fc41.noarch`
  - `qubes-core-admin-client-4.3.36-1.fc41.noarch`
  - `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`
- The global `default_dispvm` was `default-dvm`.
- The management disposable template was a throwaway clone of `fedora-44-xfce`. It had `qubes-core-admin-client-4.3.36-1.fc44.noarch` and `scrypt-1.3.3-1.fc44.x86_64`.

The sha256 of `qubes/ext/backup_restore.py`:

- stock: `c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25`
- patched, the file in the posted commit: `6af925ac9a77b478f0be0f7fc1902c6802a1ce676e36d8d7751fd880c5235afd`

The live runs swapped `qubes/ext/backup_restore.py` in the installed `qubes-core-dom0-4.3.53-1.fc41`, with the hashes checked before, during and after the revert. The test machine has no GUI session. So the test wrapper started the inner restore with `/bin/sh -c`, not with `xterm`. It also skipped `qubes.WaitForSession`. qubesd, the policy, the restore DisposableVM and the inner `qvm-backup-restore` ran unmodified.

### RPM build of the posted tree

The build ran `rpmbuild -bb` on `rpm_spec/core-dom0.spec.in` in a Fedora 41 container with the package build dependencies. Earlier core-dom0 proofs here used the same method. The source was `git archive` of each commit.

- The tested commit `2aed63d5`, without the spec line, fails with `Installed (but unpackaged) file(s) found: /usr/lib/python3.13/site-packages/qubes/tests/ext_backup_restore.py` ([rpm-build-without-spec-line.txt](rpm-build-without-spec-line.txt)).
- The posted tree `b8df7b0c` builds `qubes-core-dom0-4.4.1-1.f01spec.fc41.noarch.rpm`. The `qubes/ext/backup_restore.py` in it has the digest `6af925ac...`, which is the file of the live runs. The package also contains `qubes/tests/ext_backup_restore.py` ([rpm-build-with-spec-line.txt](rpm-build-with-spec-line.txt)).

### Unit tests and linters

The tests ran on `main` at `e4f81ba1` ([unit-3arm.log](unit-3arm.log)), with this command:

```sh
python3 -B -m pytest -v qubes/tests/ext_backup_restore.py
```

Without the change, `test_000_restore_dvm_cannot_use_existing_dvm` fails, so 1 failed and 2 passed. With the change 3 passed, and after the revert 1 failed and 2 passed again. The linters are clean: `black -l 80 --check`, and `pylint` at 10.00/10. So is mypy.

## A note that no longer applies

The report said that QubesOS/qubes-core-admin#1026 would need the same limit, because it let the restore DisposableVM create a named disposable of any existing disposable template. That note is withdrawn with the report. The revision of #1026 that is open on 18 Dec 2026 no longer adds `admin.vm.Create.DispVM`: it adds only two property reads, as [its test record](../QubesOS__qubes-core-admin__paranoid-restore-policy/README.md) shows.

## Files

- [bm-arm1-stock.log](bm-arm1-stock.log): run 1, with the stock file.
- [bm-arms23-patched-reverted.log](bm-arms23-patched-reverted.log): run 2 with the change and the three checks above, then run 3 after the revert.
- [unit-3arm.log](unit-3arm.log): the unit tests without the change, with it and after the revert, on `main` `e4f81ba1`.
- [rpm-build-without-spec-line.txt](rpm-build-without-spec-line.txt) and [rpm-build-with-spec-line.txt](rpm-build-with-spec-line.txt): the two RPM builds.
- [0001-ext-backup_restore-restrict-restored-default_dispvm.patch](0001-ext-backup_restore-restrict-restored-default_dispvm.patch): the posted commit.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Gemini 4 Neon and Claude Fable 5.2, review by Claude Opus 5.5, earlier text of this page by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, this version by Claude Opus 5.5 from a withdrawal note drafted by Claude Fable 5.2, cut-only review by GPT 6.3 Astra.

Written with AI assistance.
