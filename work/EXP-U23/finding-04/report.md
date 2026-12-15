# EXP-U23 Finding 04: `qubes/ext/admin.py` does not protect `backup-restore-*` tags, letting a `ro` GUI domain (or any qube with `admin.vm.tag.Set`) self-escalate into `85-admin-backup-restore.policy`

## Summary

In both shipped Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`) and upstream `qubes-core-admin` `main` (`d6f47cb4`), `AdminExtension.on_tag_set_or_remove()` restricts non-dom0 callers from setting or removing `created-by-*` (plus `guivm-*`, `audiovm-*`, `relayvm-*` on `main`), but does not protect `backup-restore-*`.

Those three tags (`backup-restore-mgmt`, `backup-restore-in-progress`, `backup-restore-storage`) are security-policy selectors in `/etc/qubes/policy.d/85-admin-backup-restore.policy` and are only ever managed by dom0 during `qvm-backup-restore --paranoid-mode`. Any non-dom0 qube allowed `admin.vm.tag.Set` on itself or on its own qubes can add `backup-restore-mgmt` and gain all permissions of `85-admin-backup-restore.policy`.

In particular, a GUI domain configured with the shipped `qvm.sys-gui` Salt formula in its restricted `admin-global-permissions: ro` mode (which denies global writes, VM creation, and access to out-of-scope qubes) still receives `include/admin-local-rwx` on itself and `@tag:guivm-sys-gui`. By calling `admin.vm.tag.Set+backup-restore-mgmt` on itself, `sys-gui` escapes its `ro` scope to:
- create arbitrary `AppVM`, `StandaloneVM`, and `TemplateVM` qubes via `admin.vm.Create.*` on `dom0`;
- enumerate all out-of-scope qubes (including `vault`) via `admin.vm.List` on `dom0` and `@anyvm`, plus read `provides_network` and `template_for_dispvms` on `@anyvm`;
- modify properties, features, firewall rules, tags, and volumes of any out-of-scope qube currently tagged `backup-restore-in-progress` during a paranoid backup restore.

Protecting the `backup-restore-` prefix in `qubes/ext/admin.py` also closes the dom0-side root cause of `QubesOS/qubes-issues#11358` (where a compromised paranoid-restore DisposableVM adds `backup-restore-mgmt` to a restored qube; companion client cleanup is in `QubesOS/qubes-core-admin-client#543`).

## Threat model and configuration

- **Attacker:** Compromised `sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` configured with `admin-global-permissions: ro` (opt-in restricted GUI domain), or any non-dom0 management qube granted `include/admin-local-rwx`, or a compromised paranoid-restore DisposableVM (default install when running `qvm-backup-restore --paranoid-mode`).
- **Victim / boundary crossed:** `dom0` Admin API policy boundary (`ro` GUI domain -> global VM creation, enumeration of all out-of-scope qubes such as `vault`, and write access to out-of-scope qubes undergoing paranoid restore).
- **Affected versions:** `qubes-core-dom0-4.3.53-1.fc41` (shipped R4.3.2), `release4.3` (`d092db8b`, 4.3.55), and `main` (`d6f47cb4`).
- **Severity:** MEDIUM (`[sec:mid]`; security boundary escape in opt-in `sys-gui` `ro` mode, and dom0-side enforcement for default paranoid backup restore).

## Duplicate check

- Checked tracker advisories `01..65`, `RETRACTED-03`, `02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`, `QubesOS/qubes-issues#11358`, and `QubesOS/qubes-core-admin-client#543`.
- `#11358` / `#543` address only the restore DisposableVM leaving `backup-restore-mgmt` on a restored qube in `qubesadmin/backup/dispvm.py:finalize_tags()` (`qubes-core-admin-client`).
- No upstream issue or PR exists on `QubesOS/qubes-core-admin` to protect `backup-restore-*` in `qubes/ext/admin.py` (`PROTECTED_TAG_PREFIXES`), and the `sys-gui` (`ro`) self-tagging scope escape has not been reported upstream.

## Fix

In `qubes/ext/admin.py` on `main`, add `"backup-restore-"` to `PROTECTED_TAG_PREFIXES` (1 entry, alongside `"created-by-"`, `"guivm-"`, `"audiovm-"`, `"relayvm-"`), with unit test `TC_50_Admin.test_002_backup_restore_tags_permission` covering `Set` and `Remove` for all three `backup-restore-*` tags by non-dom0 callers (denied) and by `dom0` (allowed).

- Upstream patch (`main` `d6f47cb4`): `patch/0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch` (commit `62e67368c2c21c78dbccc12b92bfdceecf638f0f`, unsigned; `black -l 80 --check` clean, `pylint` `10.00/10`).
- Shipped 4.3.53 lab port tested live: `poc/admin.py.4353-patched` (adds `"backup-restore-"` to `arg.startswith(("created-by-", "backup-restore-"))`).

## Verification

### Unit tests (three-arm, `qubes-core-admin` `main` `d6f47cb4` on `aws3`)

Log: `poc/f04-unit-run.log` (script `poc/f04_unit.sh`).

| Arm | State | `qubes/tests/ext_admin.py` | Regression (`api_admin`, `ext_gui`, `ext_audio`) |
|---|---|---|---|
| 1. Baseline | `main` `d6f47cb4` + new test only | FAIL (`test_002_backup_restore_tags_permission`, 1 failed, 4 passed) | 35 env failures (same baseline) |
| 2. Patched | Fix applied | PASS (5 passed) | 35 env failures, 0 diff vs baseline |
| 3. Reverted | Fix reverted (`git checkout -- qubes/ext/admin.py`) | FAIL (`test_002_backup_restore_tags_permission`, 1 failed, 4 passed) | - |

### Live end-to-end three-arm proof (nested Qubes OS 4.3.2 lab `u23`, `qubes-core-dom0-4.3.53-1.fc41`)

Environment: private nested Qubes OS 4.3.2 lab `u23` on `aws3` (KVM, KSM on at L0), dom0 `boot_id=0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`. Script: `poc/f04_lab.sh` + `poc/tagcheck.sh`. Logs: `poc/arms.log`, `poc/tagcheck-stock.log`, `poc/tagcheck-patched.log`, `poc/tagcheck-stock-reverted.log`.

| Arm | `qubes/ext/admin.py` | `sys-gui` sets `backup-restore-mgmt` on self | `admin.vm.Create.AppVM` (`e2e-u23-gc`) | `admin.vm.List` shows `vault` | `admin.vm.property.Set+label` on out-of-scope `e2e-u23-rip` |
|---|---|---|---|---|---|
| 1. Stock | stock 4.3.53 (`c5ddf2ec...`) | ALLOWED (`0`), tag added | ALLOWED (`0`), `e2e-u23-gc` created | YES (`1`) | ALLOWED (`0`), `gray` -> `blue` |
| 2. Patched | 4.3.53 + fix (`097b2787...`) | REFUSED, tag absent | `Request refused`, not created | NO (`0`) | `Request refused`, stays `gray` |
| 3. Reverted | stock restored (`c5ddf2ec...`, `rpm -V` clean) | ALLOWED (`0`), tag added | ALLOWED (`0`), `e2e-u23-gc` created | YES (`1`) | ALLOWED (`0`), `gray` -> `blue` |

### Must-keep-working regression list (verified in Arm 2 with fix installed)

1. `sys-gui` setting its own `keyboard-layout` feature (`admin.vm.feature.Set+keyboard-layout` -> `0`, read back `us`): PASS.
2. `sys-gui` listing in-scope qubes (`admin.vm.List` on `dom0` -> 7 in-scope/allowed qubes, `vault` absent): PASS.
3. `sys-gui` adding and removing a non-protected tag on an in-scope qube (`e2e-u23-in1`, `admin.vm.tag.Set+u23-probe` and `Remove+u23-probe` -> `0`): PASS.
4. `dom0` adding and removing `backup-restore-in-progress` (`qvm-tags e2e-u23-in1 add/del backup-restore-in-progress` -> `ok`): PASS.
5. Paranoid backup restore itself only modifies `backup-restore-*` tags from `dom0` (`qubesadmin/backup/dispvm.py`: `clear_old_tags`, `register_backup_source`, `run`, `finalize_tags`), and `backup-restore-in-progress` on newly created qubes is applied inside `qubesd` via `tag-created-vm-with` (not `admin.vm.tag.Set`).

## Files

- `patch/0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch`
- `patch/fix-protect-backup-restore-tags.bundle`
- `poc/f04_unit.sh`, `poc/f04-unit-run.log`, `poc/COMMITMSG-F04`
- `poc/f04_lab.sh`, `poc/tagcheck.sh`, `poc/admin.py.4353-patched`
- `poc/arms.log`, `poc/tagcheck-stock.log`, `poc/tagcheck-patched.log`, `poc/tagcheck-stock-reverted.log`

## Interaction with open PR `QubesOS/qubes-core-admin#1010`

Open PR `#1010` ("ext/admin: skip protected tags in tag-created-vm-with [bug:low]", head `a25d39c9`) checks `PROTECTED_TAG_PREFIXES` inside `on_tag_add()` for any non-`AdminVM` creator. Because `qvm-backup-restore --paranoid-mode` relies on `disp-backup-restore` (a `DispVM`, not `AdminVM`) carrying `features['tag-created-vm-with'] = 'backup-restore-in-progress'`, merging both this patch and `#1010` unchanged would cause `on_tag_add()` to skip `backup-restore-in-progress` and break paranoid backup restore. If both PRs are pursued, either `#1010` must check only the derived prefixes (`created-by-`, `guivm-`, `audiovm-`, `relayvm-`) or this fix should keep `backup-restore-` enforced in `on_tag_set_or_remove()` without blocking `tag-created-vm-with`. Note also that `#1010` touches `qubes/tests/ext_admin.py` right next to `test_001_derived_tags_permission` (trivial context overlap) and both patches apply cleanly to `main` individually; on `release4.3` (`d092db8b`), F04 needs the 1-line port in `poc/admin.py.4353-patched` because `1f590d4d` (`PROTECTED_TAG_PREFIXES`) is not on `release4.3`.
