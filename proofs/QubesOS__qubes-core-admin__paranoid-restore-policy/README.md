# Paranoid-mode backup restore fails on missing policy rules (QubesOS/qubes-issues#8481)

`qvm-backup-restore --paranoid-mode` (`--plan-b`) runs the restore in a
DisposableVM that may only make the Admin API calls listed in
`/etc/qubes/policy.d/85-admin-backup-restore.policy`. On Qubes OS 4.3.2 that list
still misses calls the restore makes. As a result:

- a qube whose template is missing aborts the whole restore, even with
  `--ignore-missing` or `--skip-broken` (`admin.property.Get +default_template`
  refused),
- named disposables in the backup are skipped (`admin.vm.Create.DispVM` refused),
- qube notes are lost (`admin.vm.notes.Set` refused).

The fix adds 6 lines to that policy file (7 on `main`, which also has the
`CreateInPool.*` rules from QubesOS/qubes-core-admin#959). Each new rule is
limited to the same restore DisposableVM (`@tag:backup-restore-mgmt`) and, for
calls on a qube, to the qubes being restored (`@tag:backup-restore-in-progress`).

## Patches

| File | Applies to |
|---|---|
| [patches/fix-8481-core-admin.patch](patches/fix-8481-core-admin.patch) | `qubes-core-admin` `main` at `d6f47cb4`: policy (7 lines) + integration test `test_020_restore_named_dispvm_and_notes` in `qubes/tests/integ/backupdispvm.py` |
| [patches/fix-8481-core-admin-release4.3.patch](patches/fix-8481-core-admin-release4.3.patch) | `release4.3` at `d092db8b`: same, without the `CreateInPool.DispVM` line, because `release4.3` doesn't have `1b1e456b` (#959). With `1b1e456b` cherry-picked first, the `main` patch cherry-picks cleanly. |
| [patches/fix-8481-core-admin-client.patch](patches/fix-8481-core-admin-client.patch) | Optional client-side follow-up for `qubes-core-admin-client` `main` (`9bd168a`), **not submitted**: read `default_template`/`default_dispvm` only when `--ignore-missing` will use it, and use `tags.contains_if_allowed()` after a failed `tag.Set`. Held until QubesOS/qubes-core-admin-client#543 and #545 are reviewed. |

The `main` patch gives tree `9d87225c` (the tree the lint logs below ran on).

New policy lines (release4.3 / v4.3.53 version):

```
admin.vm.Create.DispVM                     *   @tag:backup-restore-mgmt dom0                 allow target=dom0
## Allow using the default template with --ignore-missing
admin.property.Get     +default_template       @tag:backup-restore-mgmt dom0                 allow target=dom0
admin.property.Get     +default_dispvm         @tag:backup-restore-mgmt dom0                 allow target=dom0
admin.vm.notes.Set              *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
admin.vm.tag.Get                *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
```

## Live test on bare-metal Qubes OS 4.3.2

Environment: real hardware, KSM off (`/sys/kernel/mm/ksm/run` = 0), one boot for
the whole run (`boot_id 2b9452b8-...`, in every log), stock
`qubes-core-admin-client-4.3.36-1.fc41` in dom0 and the same version
(`4.3.36-1.fc44`, signed package from yum.qubes-os.org) in the restore
DisposableVM's template.

| Phase | `qubes-core-dom0` |
|---|---|
| Before | `4.3.53-1.fc41.noarch` (signed package from yum.qubes-os.org, sha256 `a76c08f5...92b3db6`) |
| After | `4.3.53-1.fix8481.fc41.noarch`: the `v4.3.53` tag plus only the policy change, built with the repo's own spec ([rpm-build/rpmbuild-v4353.sh](rpm-build/rpmbuild-v4353.sh)), sha256 `3a5a599b...6277a9f` |

The payload of the two packages differs only in `85-admin-backup-restore.policy`
and the build date inside `qubesd-query.1.gz`; all `.pyc` bodies, scriptlets and
requirements are identical ([unit/payload-diff-v4353.txt](unit/payload-diff-v4353.txt)).

Setup ([live/setup.log](live/setup.log), [live/setup.sh](live/setup.sh)): a
throwaway template `e2e-8481-tpl` (clone of `debian-13-xfce`), an AppVM
`e2e-8481-app` on it with two-line notes and a marker file, a named disposable
`e2e-8481-ndisp` (template `default-dvm`) with notes, an AppVM `e2e-8481-keep`
on `debian-13-xfce` with notes and a marker file, and a backup-storage qube
`e2e-8481-bkstore`. Backup 1 holds `e2e-8481-app` + `e2e-8481-ndisp`, backup 2
holds `e2e-8481-keep` + `e2e-8481-ndisp`. Then the three qubes and
`e2e-8481-tpl` were removed, so backup 1 has a missing template.

The host had no management DisposableVM (`management_dispvm` = None) and its
templates don't ship `qubes-core-admin-client`, so the run used a throwaway
`e2e-8481-mgmt-tpl` (clone of `fedora-44-xfce` plus the signed
`qubes-core-admin-client-4.3.36-1.fc44`, `scrypt` and `qubes-rpm-oxide`
packages) and `e2e-8481-mgmt-dvm`, set as `management_dispvm` for the run and
reset to None afterwards ([live/mgmt-pref.log](live/mgmt-pref.log)).

All restores: `qvm-backup-restore <options> -p pass -d e2e-8481-bkstore <file>`.

| Case | Options | Stock 4.3.53 | Patched |
|---|---|---|---|
| 1: backup 1 (missing template, named disposable, notes) | `--paranoid-mode --auto-close --ignore-missing` | exit 1, `Failed to access 'default_template' property`; nothing restored ([log](live/before-case1.log)) | exit 0; `e2e-8481-app` on `fedora-44-xfce` (the default template), marker file and both notes lines intact; `e2e-8481-ndisp` restored as `DispVM` on `default-dvm` with its notes ([log](live/after-case1.log)) |
| 2: backup 1 | `--paranoid-mode --auto-close --skip-broken` | exit 1, same refusal; nothing restored ([log](live/before-case2.log)) | exit 0; `e2e-8481-app` skipped as broken, `e2e-8481-ndisp` restored with its notes ([log](live/after-case2.log)) |
| 3: backup 2 (existing template) | stock: `--paranoid-mode --auto-close` | exit 0, but `e2e-8481-ndisp` not restored (`Error restoring VM e2e-8481-ndisp, skipping: ... Request refused`) and `e2e-8481-keep` restored with empty notes ([log](live/before-case3.log)) | |
| 3 (regression): backup 2, normal restore in dom0 | `--auto-close` | | exit 0; `e2e-8481-keep` (notes, marker) and `e2e-8481-ndisp` (notes) restored ([log](live/after-case3.log)) |

`qrexec-policy-daemon` journal during the stock runs (filtered for `denied`):

```
before-case1: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
before-case2: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
before-case3: qrexec: admin.vm.Create.DispVM+default-dvm: disp-backup-restore -> dom0: denied: no matching rule found
before-case3: qrexec: admin.vm.notes.Set: disp-backup-restore -> e2e-8481-keep: denied: no matching rule found
```

No call was denied in any patched run.

Notes on the run:

- A named disposable has no persistent private volume (it starts from
  `default-dvm`'s private volume each time), so the backup holds only its
  settings and notes (4.0 KiB). There is no marker file to compare for
  `e2e-8481-ndisp`.
- Every paranoid restore, stock and patched, prints `Restored domain ... was not
  tagged with restored-from-backup-* tag`. No client code sets that tag except
  this fallback, which then adds `restored-from-backup-at-<date>`. It's not
  related to the policy and isn't changed here.
- The package swap held the host's package lock, was logged, and ended with the
  stock package reinstalled; `rpm -V qubes-core-dom0` shows only the
  `/var/run/qubes` mode drift that was there before
  ([live/swap.log](live/swap.log), [live/swap_run.sh](live/swap_run.sh)).
  All test qubes were removed ([live/cleanup.log](live/cleanup.log)).

## Policy evaluation with the real qrexec parser

[unit/policy-eval-v2.txt](unit/policy-eval-v2.txt) evaluates every Admin API
call a paranoid restore makes (plus calls that must stay refused) against the
policy before and after, on `main` and `release4.3`, with
`qrexec.policy.parser.StringPolicy` from `qubes-core-qrexec` `af105736`
([unit/policy_eval.py](unit/policy_eval.py)). After the change every restore call
is allowed; `admin.vm.device.pci.Assign` on a restored qube, `tag.Get` and
`notes.Set` on a qube that isn't being restored, `admin.property.Get
+default_netvm` and `admin.vm.Create.AdminVM` stay denied. On `release4.3`
`CreateInPool.*` stays denied (that's #959, not on `release4.3`).

## Lint (Fedora 41 container)

| Check on `qubes-core-admin` | `main` `d6f47cb4` | with the patch |
|---|---|---|
| `python3 -m pylint qubes` (CI command, pylint 4.2.0) | 10.00/10 | 10.00/10 |
| `mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes` (mypy 2.4.1) | 2 errors (`qubes/ext/pci.py:46`, `qubes/tools/qubesd.py:33`) | same 2 errors |
| `black -l80 --check .` (black 26.5.1) | 144 files unchanged | 144 files unchanged |

Logs: [unit/v2-lint-core-admin-base-main.txt](unit/v2-lint-core-admin-base-main.txt),
[unit/v2-lint-core-admin-fix-8481-final.txt](unit/v2-lint-core-admin-fix-8481-final.txt).
The repo's `.pylintrc` excludes `qubes/tests/integ/backupdispvm.py`; run on that
file alone, the new test only adds the same `no-member` messages (`self.loop`,
`self.app` from the mixin) as the existing tests in it.

The integration test `test_020_restore_named_dispvm_and_notes` was not run: it
needs a dom0 where the test suite can take over `qubesd`, which a shared test
host can't give. The live run above covers the same path with the real tools.

## Optional client patch (held)

[patches/fix-8481-core-admin-client.patch](patches/fix-8481-core-admin-client.patch)
makes the client tolerate the old policy. Its new tests in
`qubesadmin/tests/backup/restore.py`:

| Test | Stock `restore.py` | Patched |
|---|---|---|
| `test_030_verify_no_default_template` | FAIL: `Unexpected call ('dom0', 'admin.property.Get', 'default_template', None)` | ok |
| `test_031_verify_no_default_dispvm` | FAIL: `Unexpected call ('dom0', 'admin.property.Get', 'default_dispvm', None)` | ok |
| `test_033_verify_default_template` (keeps `--ignore-missing` working) | ok | ok |
| `test_040_restore_tag_refused` | ERROR: `QubesDaemonAccessError` escapes the `except` block | ok |

Logs: [unit/client-prefix.log](unit/client-prefix.log),
[unit/client-postfix.log](unit/client-postfix.log). Pylint on the two changed
files: 10.00/10. Whole-package pylint (9.98/10), mypy and
`backupcompatibility` (`ENABLE_SLOW_TESTS=1`, the same 2 `test_300_r4_no_space`
errors from the container's small disk) give identical results on `main` and with
the patch ([unit/client_cmp.sh](unit/client_cmp.sh) and its logs).
