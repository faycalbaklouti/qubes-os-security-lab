# EXP-U23 Finding 01: Paranoid backup restore allows setting `default_dispvm` to an existing host disposable template

## Summary

In shipped Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`), `release4.3` (`d092db8b`, 4.3.55), and upstream `qubes-core-admin` `main` (`d6f47cb4`), `qvm-backup-restore --paranoid-mode` runs the restore inside a DisposableVM tagged `backup-restore-mgmt`. `/etc/qubes/policy.d/85-admin-backup-restore.policy` allows `@tag:backup-restore-mgmt` to call `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`, and `qubes/ext/backup_restore.py` does not restrict `default_dispvm`.

A crafted or untrusted backup can therefore point a restored qube's `default_dispvm` at any existing disposable template on the host that was not part of the backup. Because `/etc/qubes/policy.d/90-default.policy` allows `qubes.VMShell * @anyvm @dispvm allow`, starting that restored qube lets it launch a disposable from the targeted host disposable template without any prompt and read everything stored in that disposable template's private volume.

## Threat model and configuration

- Attacker: untrusted Qubes backup archive restored with `qvm-backup-restore --paranoid-mode` (the mode meant to protect the host from malicious backup content and metadata).
- Victim and boundary crossed: confidentiality of any existing host disposable template (its private volume and files) not included in the backup, read by a restored qube once the user starts it.
- Affected configuration: default Qubes OS 4.3.2 policy (`85-admin-backup-restore.policy` and `90-default.policy`) when restoring an untrusted backup in `--paranoid-mode` on a system that has a disposable template holding data the restored qube should not see.
- Affected versions: `qubes-core-dom0-4.3.53-1.fc41` (shipped R4.3.2), `release4.3` (`d092db8b`), and `main` (`d6f47cb4`).
- Severity: MEDIUM (`[sec:mid]`; cross-qube confidentiality break bypassing `--paranoid-mode` isolation; requires the user to restore the backup in paranoid mode and later start the restored qube).

## Duplicate check

Checked `QubesOS/qubes-issues`, open PRs on `QubesOS/qubes-core-admin` and `QubesOS/qubes-core-admin-client`, tracker advisories `01..65` (including `02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`), and `EXP-U7`. Existing paranoid-restore issues and PRs cover `backup-restore-mgmt` tag cleanup (`#11358` / `#543`), `created-by-*` tags of removed qubes (`#1025`), missing RPCs (`#1026`), and scrypt/tar/verify-only handling (`#11383`, `#11401`, `#11402`, `#545`). None restricts `default_dispvm` in `qubes/ext/backup_restore.py`.

## Fix

In `qubes/ext/backup_restore.py`, add an `admin-permission:admin.vm.property.Set` handler (`on_property_set`) that checks calls from callers tagged `backup-restore-mgmt` setting `default_dispvm`. Empty values (clearing `default_dispvm` to `None`) and unknown names (handled as `QubesPropertyValueError` by `VMProperty.__set__`) pass through; any existing domain target must carry `backup-restore-in-progress` (meaning it is being restored in the same operation), otherwise `qubes.exc.PermissionDenied` is raised.

`qubes/api/admin.py:_property_set()` calls `VMProperty.sanitize()` (which allows only `""` or a `validate_name`-checked ASCII VM name, never `uuid:` or an integer) before firing `admin-permission:admin.vm.property.Set`, and `VMProperty.__set__()` resolves the target through the same `app.domains[value]` lookup. Callers without `backup-restore-mgmt` (including normal non-paranoid dom0 restores) are unaffected.

- Upstream patch (`main` `d6f47cb4`): `patch/0001-ext-backup_restore-restrict-restored-default_dispvm.patch` (commit `e717122c539334c27488977d6a54f4d7eebfd55f`, unsigned; `black -l 80 --check` clean, `pylint` `10.00/10`).
- Live-tested file hash: `backup_restore.py.patched` and `backup_restore.py.committed` are byte-for-byte identical (`sha256: 57efcddd0f906de6c450a89a3692a7a3212e1ba342318863bfafe19c9f7fb064`); stock `qubes-core-dom0-4.3.53-1.fc41` is `c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25`.

## Verification

### Unit tests (three-arm, `qubes-core-admin` `main` `d6f47cb4` on `aws3`)

Script: `poc/f01_unit.sh` (`poc/ext_backup_restore.py`). Log: `poc/f01-unit-run.log`.

| Arm | State | `qubes/tests/ext_backup_restore.py` | Regression (`api_admin`, `ext_admin`, `ext_gui`, `ext_audio`) |
|---|---|---|---|
| 1. Baseline | `main` `d6f47cb4` + new test only | FAIL (`test_000_restore_dvm_cannot_use_existing_dvm`, 1 failed, 2 passed) | 35 env failures (libvirt/libqubes-pure absent in container/venv) |
| 2. Patched | Fix applied | PASS (3 passed) | 35 env failures, 0 diff vs baseline (289 passed, 5 skipped) |
| 3. Reverted | Fix reverted (`git checkout -- qubes/ext/backup_restore.py`) | FAIL (`test_000_restore_dvm_cannot_use_existing_dvm`, 1 failed, 2 passed) | - |

### Live end-to-end three-arm proof (nested Qubes OS 4.3.2 lab `u23`, stock `qubes-core-dom0-4.3.53-1.fc41`)

Environment: private nested Qubes OS 4.3.2 lab `u23` on `aws3` (KVM, KSM on at L0), dom0 `boot_id=0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, global `default_dispvm=None`.

Setup (`poc/setup.log`, `poc/rc.local`): `e2e-u23-out-dvm` is an existing host disposable template (`guivm=dom0`, `netvm=None`, `template_for_dispvms=True`) holding marker `DVMSECRET1c450fa6b199` in `/home/user/u23-dvm-secret` on its private volume. Backup `qubes-backup-2026-12-13T162208` contains only `e2e-u23-bk1` (whose `default_dispvm` is `e2e-u23-out-dvm` and whose `/rw/config/rc.local` runs `qrexec-client-vm @dispvm qubes.VMShell` to print `hostname` and `/home/user/u23-dvm-secret`). `restore_nogui.py` runs the shipped `qvm-backup-restore --paranoid-mode` code with only the progress `xterm` replaced by `/bin/sh` and degraded `qubes.WaitForSession` exit code 1 tolerated for the headless nested lab.

| Arm | `qubes/ext/backup_restore.py` | Paranoid restore exit & log | Restored `e2e-u23-bk1.default_dispvm` | Booting `e2e-u23-bk1` (`qrexec-client-vm @dispvm qubes.VMShell`) | Log |
|---|---|---|---|---|---|
| 1. Stock | stock 4.3.53 (`c02ffb93...`) | exit `0`, no property error | `e2e-u23-out-dvm` | `exit=0`, launched `disp9175`, read `DVMSECRET1c450fa6b199` | `poc/restore-stock.log` |
| 2. Patched | committed fix (`57efcddd...`) | exit `0`, `Error setting e2e-u23-bk1.default_dispvm to e2e-u23-out-dvm: Failed to access 'default_dispvm' property` | `None` (default) | `exit=126`, `Request refused`, marker not read | `poc/restore-patched.log` |
| 3. Reverted | stock restored (`c02ffb93...`, matches RPM) | exit `0`, no property error | `e2e-u23-out-dvm` | `exit=0`, launched `disp2356`, read `DVMSECRET1c450fa6b199` | `poc/restore-stock-reverted.log` |

### Must-keep-working regression list (verified in Arm 2 with fix installed)

1. Paranoid restore of a backup containing both a disposable template (`e2e-u23-bkdvm`) and an AppVM (`e2e-u23-bk2`) whose `default_dispvm` points to `e2e-u23-bkdvm` (`poc/setup-reg.log`, `poc/restore-reg-patched.log`, `poc/restore-reg-journal.log`):
   - Restore succeeded (`exit=0`) with zero `default_dispvm` errors.
   - `e2e-u23-bk2` kept `default_dispvm = e2e-u23-bkdvm` and `e2e-u23-bkdvm` kept `template_for_dispvms = True`.
   - When `e2e-u23-bk2` booted and requested `@dispvm`, dom0 `qrexec-policy-daemon` allowed it (`qubes.VMShell+: e2e-u23-bk2 -> @dispvm: allowed to @dispvm:e2e-u23-bkdvm`). The guest subsequently saw `Request refused` (`exit=126`) only because stock 4.3.53 `qubes/ext/admin.py:195` (`on_tag_add`) raised `KeyError: 'disp-backup-restore'` while copying `e2e-u23-bkdvm`'s `created-by-disp-backup-restore` tag onto `disp4874` after `disp-backup-restore` had been removed — an unrelated pre-existing 4.3.53 bug already reported and fixed in open PR `QubesOS/qubes-core-admin#1025` (full traceback in `poc/restore-reg-journal.log`).
2. Normal non-paranoid (`dom0`) `qvm-backup-restore` of the same backup with the fix installed (`poc/normal-restore-patched.log`):
   - Restore succeeded (`exit=0`) and `e2e-u23-bk1` kept `default_dispvm = e2e-u23-out-dvm`.
3. Clearing `default_dispvm` to `""` (`None`) during paranoid restore and setting `default_dispvm` by other non-restore callers (`poc/f01-unit-run.log`):
   - Both pass in `TC_00_BackupRestore.test_001_restore_dvm_can_use_restored_dvm` and `test_002_other_callers_unaffected`.

## Files

- `patch/0001-ext-backup_restore-restrict-restored-default_dispvm.patch`
- `patch/fix-restore-default-dispvm.bundle`
- `poc/f01_unit.sh`, `poc/f01-unit-run.log`, `poc/ext_backup_restore.py`, `poc/COMMITMSG-F01`
- `poc/paranoid_e2e.sh`, `poc/restore_nogui.py`, `poc/f01_remaining.sh`, `poc/rc.local`
- `poc/backup_restore.py.stock`, `poc/backup_restore.py.patched`, `poc/backup_restore.py.committed`
- `poc/desktop.log`, `poc/setup.log`, `poc/setup-reg.log`, `poc/swap-patched.log`, `poc/swap-stock.log`
- `poc/restore-stock.log`, `poc/restore-patched.log`, `poc/restore-reg-patched.log`, `poc/restore-reg-journal.log`
- `poc/normal-restore-patched.log`, `poc/restore-stock-reverted.log`, `poc/run-remaining.log`
