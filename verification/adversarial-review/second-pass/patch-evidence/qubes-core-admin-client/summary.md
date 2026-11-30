# qubes-core-admin-client: finalize_tags() test regression fixed

Repo: `/srv/qubes-lab/repos/qubes-core-admin-client`, local branch `fix/security-hardening`; upstream `origin/main` = `5b0fa85` (version 4.4.3).

**What was wrong.** The hardening commit `085ddf8` made `RestoreInDisposableVM.finalize_tags()` (`qubesadmin/backup/dispvm.py`) call `domain.tags.discard()` for `backup-restore-mgmt` and `backup-restore-storage` on every restored qube. `Tags.discard()` always sends `admin.vm.tag.Remove`, so a qube without those tags still got two Remove calls. As a result, the upstream test `TC_00_RestoreInDispVM.test_060_finalize_tags` failed with `Unexpected call ('restored1', 'admin.vm.tag.Remove', 'backup-restore-mgmt', None)`.

**What changed.** `finalize_tags()` now reads each restored qube's tag list once. This is the same `admin.vm.tag.List` call the `restored-from-backup-*` check already made. It then removes `backup-restore-mgmt` (`self.dispvm_tag`) and `backup-restore-storage` (`self.storage_tag`) only when they are in that list, and the docstring now says so. The new test `test_061_finalize_tags_remove_privileged_tags` uses two restored qubes: `restored1` carries `backup-restore-mgmt` and `restored2` carries `backup-restore-storage`. The strict Admin API mock requires the Remove call for the tag each qube has, and fails on any call it does not expect. The fix and the test were amended into the hardening commit, so no commit in the series breaks test_060.

## Before / after

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| `finalize_tags()` removes `backup-restore-mgmt` / `backup-restore-storage` only when the restored qube has the tag (no `admin.vm.tag.Remove` call for an absent tag) | `TC_00_RestoreInDispVM.test_060_finalize_tags` (existing upstream test, unchanged) | **FAIL** on old branch tip `085ddf8`: `AssertionError: Unexpected call ('restored1', 'admin.vm.tag.Remove', 'backup-restore-mgmt', None)` (module: 1 failed, 20 passed) | **PASS** on `05b48e0` (module: 22 passed) | before: `logs/01-before-085ddf8_dispvm-module.log`; after: `logs/04-after-final-05b48e0_test060-061.log`, `logs/05-after-final-05b48e0_dispvm-module.log` |
| A restored qube that carries `backup-restore-mgmt` or `backup-restore-storage` has exactly that tag removed (the intended hardening, kept) | `TC_00_RestoreInDispVM.test_061_finalize_tags_remove_privileged_tags` (new) | **FAIL** on origin/main code (no hardening): `assertAllCalled` reports that the expected Remove calls (`backup-restore-mgmt` on restored1, `backup-restore-storage` on restored2) were never made. **FAIL** on `085ddf8` code: `Unexpected call ('restored1', 'admin.vm.tag.Remove', 'backup-restore-storage', None)` | **PASS** on `05b48e0` | before: `logs/03-before-origin-main-code_new-test-file_test060-061.log`, `logs/02-before-085ddf8-code_new-test-file_test060-061.log`; after: `logs/04-after-final-05b48e0_test060-061.log` |

For the "before" runs of the new test, the final test file was checked out into a scratch worktree at the old code (`origin/main` or `085ddf8`) and only test_060 and test_061 were run. Each log header records the HEAD, the modified test file and the code path under test. All runs used `/srv/qubes-lab/.venv/bin/python` (Python 3.12.3, pytest 9.2.0) inside scratch worktrees with `PYTHONPATH=<worktree>:<worktree>/test-packages`, after `setuptools.setup() egg_info` (the repo has no setup.py, only pyproject.toml).

## Tests failing only on the branch

**None.**

- `qubesadmin/tests/backup/dispvm.py` (the test module for both touched files): origin/main has 17 passed; the final branch has 22 passed. That is the same 17 plus the branch's new test_051, test_061, test_110, test_111 and test_112. No test fails only on the branch (`logs/00-upstream-origin-main_dispvm-module.log`, `logs/05-after-final-05b48e0_dispvm-module.log`, `logs/06-compare_dispvm-module_upstream-vs-final.txt`).
- Extra check, the whole `qubesadmin/tests` tree (pytest `-o python_files='*.py' --continue-on-collection-errors`): origin/main has 667 passed, 1 failed, 62 skipped, 2 xfailed and 2 errors; the final branch has 674 passed with the same 1 failed, 62 skipped, 2 xfailed and 2 errors. No test fails only on the branch (`logs/07-full-suite_upstream-origin-main.log`, `logs/08-full-suite_final-05b48e0.log`, `logs/13-compare_full-suite_upstream-vs-final.txt`). These problems already exist on both trees and are unrelated to this change:
  - `qubesadmin/tests/app.py::TC_20_QubesLocal::test_014_run_service_prefix_data` expects `-T` in the `qrexec-client` command line and fails the same way on origin/main.
  - `qubesadmin/tests/tools/qvm_start_daemon.py` and `qubesadmin/tests/tools/qvm_template.py` cannot be imported in the lab venv (no `xcffib` / `rpm` Python module), so their tests did not run on either tree.

## pylint

Upstream CI (`.gitlab-ci.yml`, job `checks:pylint`) runs `PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`. I ran pylint 4.1.5 (astroid 4.3.4) with the repo `.pylintrc` and the same flags on the two touched files. It was installed into a scratch `--target` directory, not the shared venv, and removed afterwards. Result: 0 messages on origin/main and 0 messages on the final branch, exit code 0 for both (`logs/09-pylint-install.log`, `logs/10-pylint_upstream-origin-main.log`, `logs/11-pylint_final-05b48e0.log`).

## Patch export and git am proof

- Patch: `qubes-core-admin-client.patch` (24616 bytes, sha256 `a082a80c85ff3e2e61faa5f70c9928919e44157602ed9fbf6b24c88991f28eff`), created with `git format-patch --stdout origin/main..fix/security-hardening`. It contains 0 secret-pattern hits, and each of its 2 patches carries the co-author trailer.
- Proof line (`logs/12-git-am-proof.log`): on a fresh worktree at origin/main `5b0fa85`, `git am qubes-core-admin-client.patch` applied both patches and printed **`git am exit code: 0`**. The resulting tree `c50c8510742737df88e550f8d4bcc31104b578a0` equals the tree of `fix/security-hardening` (`tree match: yes`).

## Final commit list

```
$ git log --oneline origin/main..fix/security-hardening
05b48e0 backup: strip restore privilege tags from restored qubes
e602ba5 fix: harden paranoid restore cleanup and qubesd error parsing
```

- `05b48e0` replaces `085ddf8` (`security(backup): strip privileged backup-restore-mgmt/storage tags from restored qubes in finalize_tags()`). It has the same purpose, plus the conditional removal, test_061, the docstring update, and a message in upstream style that explains why the tags are removed. `e602ba5` is unchanged. Both commits use the repo identity (faycalbaklouti) and carry the `Co-authored-by: sisyphus-dev-ai` trailer once.

## Notes

- `/srv/qubes-lab/patches/qubes-core-admin-client.patch` was outside this task's write scope. It still holds the old export with `085ddf8` (which breaks test_060); replace it with this patch when the tracker is next updated.
- No live dom0 restore was run (the live Qubes VM was out of scope). The evidence is the unit tests with the strict Admin API mock.
- `e602ba5` bundles four changes that touch separate files (backup cleanup, qubesd error-frame parsing, qvm-notes quoting, qvm-template key paths). I left it unchanged; its qvm-template tests could not run in this venv (no `rpm` module).
- Helper scripts used for the evidence are kept next to this file: `run-tests.sh`, `compare-outcomes.py`, `verify2.sh`, `verify3.sh`. The scratch worktrees under `scratch/` were removed, and `git worktree list` now shows only the main checkout.

IMPROVE_COMPLETE
