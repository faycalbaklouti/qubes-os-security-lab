# qubes-core-admin: `created-by-*` tags of removed qubes break disposables and `qvm-tags`

Upstream: QubesOS/qubes-issues#9963, QubesOS/qubes-issues#8618, QubesOS/qubes-issues#9256. The PR to `QubesOS/qubes-core-admin` is not opened yet.

A disposable template restored with `qvm-backup-restore --paranoid-mode` carries the tag `created-by-disp-backup-restore`. That restore qube is gone after the restore. On stock `qubes-core-dom0` 4.3.53, every disposable started from such a template fails with `KeyError: 'disp-backup-restore'` in `qubesd`, because the disposable copies the tag and the `created-by-*` handlers look up the missing creator. Adding such a tag by hand (`qvm-tags <vm> add created-by-<removed qube>`) fails the same way.

The fix has two commits on top of `qubes-core-admin` `main` (`d6f47cb4`):

| Commit | Change | Effect |
|---|---|---|
| 1 `2b790c4d` `ext: tolerate created-by-* tags for removed qubes` | `qubes/ext/admin.py`, `qubes/ext/gui.py`: return early when the creator doesn't exist | Fixes all three `KeyError`s, no policy behaviour change |
| 2 `6c44c869` `dispvm: don't copy created-by-* tags from template` | `qubes/vm/dispvm.py`: skip `created-by-*` when copying template tags | Disposables no longer inherit who created their template |

Patches: [`patches/`](patches/).

## Live result (nested Qubes OS 4.3.2 lab, `qubes-core-dom0` 4.3.53, Xen 4.19.6)

| Case | Stock `4.3.53-1.fc41` | Patched `4.3.53-1.fix9963v2.fc41` |
|---|---|---|
| `qvm-create --class DispVM --template e2e-9963-dvm ... e2e-9963-named` | `Got empty response from qubesd`, `KeyError: 'disp-backup-restore'` | created; tags `created-by-dom0`, `e2e-keep-tag`, no `created-by-disp-backup-restore` |
| `qvm-run -p --dispvm=e2e-9963-dvm 'echo ok'` | `Got empty response from qubesd`, exit 255 | prints `ok`, exit 0 |
| `admin.vm.CreateDisposable` on `e2e-9963-dvm` | `KeyError: 'disp-backup-restore'` | `disp7189` with `created-by-dom0`, `disp-created-by-dom0`, `e2e-keep-tag` |
| `qvm-tags e2e-9963-tagvm add created-by-disp-backup-restore` (#9256) | error, `KeyError` in journal | exit 0, 0 `KeyError`s |
| Regression: existing creator with `tag-created-vm-with` and `set-created-guivm` | (not affected) | child gets `e2e-propagated-tag` and `guivm` = `e2e-9963-guivm` |

The patched RPM was built from tag `v4.3.53` plus the runtime part of both commits ([`rpm-build/patch-applied-on-v4.3.53.diff`](rpm-build/patch-applied-on-v4.3.53.diff)). On `v4.3.53` and `release4.3`, `set_guivm_on_created_by` has an older body, so `gui.py` needed a context-only adaptation (the same `try`/`except KeyError` around the creator lookup). The `sha256sum` of the installed `dispvm.py`, `admin.py` and `gui.py` after the swap matches that source tree.

Logs:
- [`e2e/01-setup.log`](e2e/01-setup.log): stock dom0 creates `e2e-9963-dvm` (`template_for_dispvms=True`, tag `e2e-keep-tag`), backs it up, removes it, and restores it with `--paranoid-mode`. After that it has `created-by-disp-backup-restore`.
- [`e2e/02-before.log`](e2e/02-before.log): stock, all four failing cases with the `qubesd` journal.
- [`e2e/03-swap-after-regression-revert.log`](e2e/03-swap-after-regression-revert.log): install the patched RPM, restart `qubesd`, run the same cases plus the regression check, remove all test qubes, downgrade to the stock RPM. `rpm -V qubes-core-dom0` after the revert shows only `.M....... /var/run/qubes`, which was there before the swap too.

## Unit tests and checks (Fedora 41 container)

[`unit/10-prefix-fail-postfix-pass.log`](unit/10-prefix-fail-postfix-pass.log):

| New test | `origin/main` code | commit 1 | commit 2 |
|---|---|---|---|
| `ext_admin.py` `TC_50_Admin.test_000_tag_add_missing_creator` | FAIL `KeyError: 'removed'` | PASS | PASS |
| `ext_gui.py` `TC_72_CreatedBy.test_010_missing_creator` | FAIL `KeyError: 'removed'` | PASS | PASS |
| `ext_gui.py` `TC_72_CreatedBy.test_000_set_created_guivm` | PASS | PASS | PASS |
| `vm/dispvm.py` `TC_00_DispVM.test_010_create_direct_tags` | | FAIL (`created-by-test-vm-alt` copied) | PASS |

- [`unit/20-modules.log`](unit/20-modules.log): `ext_admin.py`, `ext_gui.py`, `vm/dispvm.py`: 54 passed.
- [`unit/30-lint.log`](unit/30-lint.log): `black 26.5.1 -l 80 --check` clean, `pylint` 10.00/10, `mypy` no issues.
- [`unit/40-merge-tree-cherry-pick.log`](unit/40-merge-tree-cherry-pick.log): `git merge-tree` with QubesOS/qubes-core-admin#1010 (`pull/1010/head` `a25d39c9`, also touches `on_tag_add`) is clean in both orders. A plain `cherry-pick` onto `release4.3` and `v4.3.53` conflicts only in `gui.py` (older function body there).
- [`unit/50-release4.3-backport.log`](unit/50-release4.3-backport.log): both commits on `release4.3` (`d092db8b`) with that `gui.py` context fix: 42 passed, 1 skipped.

## Setup notes

- Lab: Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `xen-4.19.6-7.fc41`) running nested under KVM. KSM was off in the Qubes dom0 (`/sys/kernel/mm/ksm/run` = 0) and on in the outer KVM host (= 1). This is a functional test, so KSM doesn't affect the result.
- `qvm-backup-restore --paranoid-mode` needs the backup to come from a qube, so the backup was written to and read from a throwaway qube with `-d e2e-9963-bkstore`.
- The lab dom0 has no logged-in desktop session (only the greeter on `:0`). The setup script starts `qvm-start-daemon disp-backup-restore` on `:0` itself so the restore disposable gets its GUI daemon ([`e2e/01-guid-for-restore-dispvm.log`](e2e/01-guid-for-restore-dispvm.log)).
- The RPM swap held the shared lab lock for the swap, AFTER and revert section only ([`e2e/SWAP.log.snapshot`](e2e/SWAP.log.snapshot)).
- Scripts: [`e2e/`](e2e/) (`common.sh`, `01-setup.sh`, `02-before.sh`, `03-after.sh`), [`scripts/`](scripts/) (unit/lint runner, backport, RPM build). RPM hashes: [`rpm-build/SHA256SUMS`](rpm-build/SHA256SUMS), [`rpm-build/SHA256SUMS-stock`](rpm-build/SHA256SUMS-stock).
