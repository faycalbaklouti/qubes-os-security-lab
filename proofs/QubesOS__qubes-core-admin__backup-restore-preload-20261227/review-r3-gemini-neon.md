# Round-3 Independent Cross-Family Security & Shape Sign-Off — R5-03 (`qubes-core-admin-client` + `qubes-core-admin`)

- **Author model:** Claude Sonnet 5.6
- **Reviewer model:** Gemini 4 Neon (strict read-only independent review)
- **Workspace:** `/tmp/deep-races-20261227/fix-r5-03-backup-preload/`
- **Per-repo verdicts:**
  - `repo-client` (`QubesOS/qubes-core-admin-client`, exact `HEAD^{tree}` `30daf2fe65884a0ac094dac0bfc97a2a17095a8b`): **`SHIP`** (Shape verdict C5.5: **`ship`**)
  - `repo-admin` (`QubesOS/qubes-core-admin`, exact `HEAD^{tree}` `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`): **`CHANGES_NEEDED`** (Shape verdict C5.5: **tree content is `ship`-ready, but commit split violates C4.7 and contradicts `SUMMARY.md`**)

---

## Executive Summary

1. **`repo-client` (`QubesOS/qubes-core-admin-client`) — `SHIP`**:
   All round-2 blockers and test issues are cleanly resolved. The `qubesadmin/backup/dispvm.py` hunk (and `test_060`/`test_061` edits) were dropped, leaving paranoid-mode enforcement cleanly on the server side (`QubesOS/qubes-core-admin`). Commit 1 (`67711d438012700ab08b11611c262c4800dc9d87`) modifies ONLY `qubesadmin/backup/restore.py` (zero test files, 100% C4.7 compliant) and passes all existing tests on its own. Commit 2 (`0181e37577c607c90dbce8634d307abb8cc90364`) modifies ONLY `qubesadmin/tests/backup/restore.py`. All 5 new unit tests (`test_024`–`test_028`) were empirically proven non-tautological via targeted mutations — in particular, deleting `if not self.options.verify_only:` causes `test_025_preload_feature_not_restored_in_verify_only` to FAIL (`['feature:preload-dispvm-max'] != []`), and `test_028` catches deferred restore running on `extract_error`. `unittest` (53 tests OK, skipped=20; 40 targeted tests OK), `pylint` (`10.00/10`), `style-check` (`0 failures`, all 4 shape WARNs justified in `SUMMARY.md`), and `git am` replay parity (`30daf2fe65884a0ac094dac0bfc97a2a17095a8b`) all pass. When opening the PR, include a `Requires:` link to the companion `qubes-core-admin` PR.

2. **`repo-admin` (`QubesOS/qubes-core-admin`) — `CHANGES_NEEDED` (commit-split regression in round 3)**:
   The round-2 CI `mypy` error is fixed (`assert isinstance(self, qubes.vm.BaseVM)` in `can_preload()` -> 0 errors in `qubes/vm/mix/dvmtemplate.py`), and the final tree (`f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`) passes `pytest` (16 passed + 36 `dispvm` + 11 `backup`), `pylint` (`10.00/10`), `black -l80`, policy evaluation, and `style-check`. **However, the 2-commit split broke during the round-3 rebase**:
   - **Commit 1** (`4c3601dfcf25f3674a56c0454dc268559ec7df41`, `backup: do not preload disposables during restore`) modifies **`qubes/tests/vm/mix/dvmtemplate.py` (+13 lines)**, containing BOTH the 2 assertions added to `test_010_dvm_preload_can` AND the entire new method `test_014_dvm_preload_skips_restore_in_progress`. This violates C4.7 ("Tests never go into the fix commit").
   - **Commit 2** (`71e55cc5266d2600b792157338951c0c085cc94a`, `tests: cover preload skipped during backup restore`) adds **zero tests**: its diff is purely a `-11/+11` relocation moving `test_014_dvm_preload_skips_restore_in_progress` below `test_013_dvm_preload_get_treshold`, leaving `test_010`'s additions in Commit 1 and making Commit 2's commit message factually misleading.
   - `SUMMARY.md` inaccurately states `"Commit 1 is production-only (policy + dvmtemplate.py, zero test files); all tests are in Commit 2"` and `"Commit 1 only (4c3601df): 15 passed; HEAD (71e55cc5): 16 passed"` — empirically, `4c3601df` already collects and runs **16** tests, not 15.

---

## 1. Exact Trees, `git am` Replay Parity, and Cleanliness

| Repo | Base | HEAD | Expected `HEAD^{tree}` | Actual `HEAD^{tree}` | `git am` Replay C1 / HEAD Tree | Working Tree Clean? |
|---|---|---|---|---|---|---|
| `repo-client` | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | `0181e37577c607c90dbce8634d307abb8cc90364` | `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` | `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` (MATCH) | C1 `d282b44fe17fddcf8c8e715d2bc7ba5fd1ed1454` (MATCH) / HEAD `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` (MATCH) | YES |
| `repo-admin` | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `71e55cc5266d2600b792157338951c0c085cc94a` | `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` | `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` (MATCH) | C1 `4e738176ce85343560b608509969ec12d4b9cc4e` (MATCH) / HEAD `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` (MATCH) | YES |

- Author and committer across all 4 commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Zero `Co-authored-by` or `Signed-off-by` trailers (C5.3 pass).
- Both exported patch sets (`patches-client/` and `patches-admin/`) replay cleanly via `git am` onto their respective bases in isolated temporary clones, reproducing byte-identical Commit 1 and HEAD trees.
- Both repositories remain completely unmodified and untracked-clean (`git status --porcelain --untracked-files=all` is empty before and after all read-only checks with `PYTHONDONTWRITEBYTECODE=1`).

---

## 2. `repo-admin` (`QubesOS/qubes-core-admin`) Empirical Verification

### Blocking Finding: C4.7 Commit Separation Violation
`git log --reverse --stat 8e45f31d..HEAD` and `patches-admin/*.patch` show:
- **Commit 1** (`4c3601dfcf25f3674a56c0454dc268559ec7df41`, `backup: do not preload disposables during restore`):
  - `qubes-rpc-policy/85-admin-backup-restore.policy |  5 ++++-`
  - **`qubes/tests/vm/mix/dvmtemplate.py               | 13 +++++++++++++`**  <-- **BLOCKING (C4.7 violation)**
  - `qubes/vm/mix/dvmtemplate.py                     |  7 +++++++`
  - Running `pytest -p no:cacheprovider -v qubes/tests/vm/mix/dvmtemplate.py` on `4c3601df` collects and passes **16** items (including `test_014_dvm_preload_skips_restore_in_progress`), not 15 as stated in `SUMMARY.md`.
  - Running `style-check --kind shape` on `4c3601df` alone confirms `INFO test-ratio: 9 test code lines for 4 non-test lines`.
- **Commit 2** (`71e55cc5266d2600b792157338951c0c085cc94a`, `tests: cover preload skipped during backup restore`):
  - `qubes/tests/vm/mix/dvmtemplate.py | 22 +++++++++++-----------` (only moves `test_014_dvm_preload_skips_restore_in_progress` down 37 lines; zero net test additions).

### All Other Checks on `repo-admin` Final Tree (`f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`) — PASS
- **CI `mypy`** (`/tmp/rev-core-admin-1011-20261226/venv/bin/mypy --cache-dir=/dev/null --ignore-missing-imports --exclude tests/ qubes`):
  - Base `8e45f31d`: 3 errors (`qubes/vm/dispvm.py:803`, `qubes/ext/pci.py:46`, `qubes/tools/qubesd.py:33`); 0 errors in `dvmtemplate.py`.
  - HEAD `71e55cc5`: exact same 3 pre-existing errors; **0 errors in `qubes/vm/mix/dvmtemplate.py`**. Round-2 line-723 error is resolved by `assert isinstance(self, qubes.vm.BaseVM)`.
- **`pytest -p no:cacheprovider -v qubes/tests/vm/mix/dvmtemplate.py`** (`PYTHONPATH=test-packages:.:/tmp/rev-core-admin-1011-20261226/qubes-core-qrexec`):
  - HEAD: **16 passed** (`rc=0`).
  - Additional regression suites on HEAD: `qubes/tests/vm/dispvm.py` (**36 passed**), `qubes/tests/backup.py` (**11 passed**).
  - Negative arm (base `8e45f31d` + HEAD `dvmtemplate.py` tests in temp clone): **2 failed, 14 passed** (`test_010_dvm_preload_can` fails `AssertionError: True is not false`; `test_014_dvm_preload_skips_restore_in_progress` fails `Expected 'from_appvm' to not have been called. Called 2 times.`).
- **Policy parsing & evaluation** (`qrexec.policy.parser.StringPolicy` on `qubes-rpc-policy/85-admin-backup-restore.policy`):
  - 22 rules parsed cleanly.
  - `admin.vm.feature.Set +preload-dispvm-max` (`@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress`): `AccessDenied` (line 19).
  - `admin.vm.feature.Set +preload-dispvm-delay`: `AccessDenied` (line 20).
  - `admin.vm.feature.Set +other-feature`: `AllowResolution target=dom0` (line 21).
  - `admin.vm.feature.Remove`, `admin.vm.tag.Remove`, `admin.vm.CreateDisposable +preload`: `AccessDenied`.
  - Confirmed `get_feat_preload_max()` (`dvmtemplate.py:682-685`) applies global `dom0` `preload-dispvm-max` only when `self == getattr(self.app, "default_dispvm", None)`, which `disp-backup-restore` cannot modify.
- **`pylint`** (both venv and `/usr/local/bin/pylint` on `qubes/vm/mix/dvmtemplate.py` and `qubes/tests/vm/mix/dvmtemplate.py`): **`10.00/10`** (0 messages).
- **`black -l80 --check --diff`**: **PASS** (`2 files would be left unchanged`).
- **Added Python lines > 80 chars**: **0**.
- **`style-check --kind commit-msg --repo QubesOS/qubes-core-admin`**:
  - Commit 1 (`4c3601df`): `0 failures, 1 warnings` (`WARN prefix: 'backup:'`, 49 chars).
  - Commit 2 (`71e55cc5`): `0 failures, 0 warnings` (50 chars).
- **`style-check --kind shape --repo QubesOS/qubes-core-admin --base 8e45f31d`**:
  - `0 failures, 1 warnings` (`WARN same-stmt: qubes/vm/mix/dvmtemplate.py:723 assert isinstance(self, qubes.vm.BaseVM)`, justified in `SUMMARY.md` as matching the 15 other type-annotated methods in `DVMTemplateMixin` for CI `mypy`).
- **Non-blocking test observation**: Deleting only the early return in `on_domain_preload_dispvm_used()` (lines 550-552) while keeping `can_preload()`'s guard (lines 724-725) still leaves `test_014` passing (because `TC_00_DVMTemplateMixin` passes `supports_preload()` with `delay=0` and hits `can_preload()` at line 563). Deleting `can_preload()`'s guard causes `test_010` to fail. Keeping lines 550-552 is still sound in production because it prevents `supports_preload()` from raising `QubesValueError` on partially restored templates and avoids `asyncio.sleep(delay)` and `remove_preload_excess()`.

---

## 3. `repo-client` (`QubesOS/qubes-core-admin-client`) Empirical Verification

### Scope, Commit Split, and Code Review — PASS
- **`dispvm.py` cleanly dropped**: `git diff e25f8150ed9631953c43d79fd1939bcd8ce3d510..HEAD -- qubesadmin/backup/dispvm.py qubesadmin/tests/backup/dispvm.py` is empty.
- **Strict 2-commit separation (C4.7)**:
  - Commit 1 (`67711d438012700ab08b11611c262c4800dc9d87`, `backup: defer preload restore until after VM data`): modifies ONLY `qubesadmin/backup/restore.py` (`+32/-5`). **Zero test files.**
  - Commit 2 (`0181e37577c607c90dbce8634d307abb8cc90364`, `tests: cover deferred preload restore`): modifies ONLY `qubesadmin/tests/backup/restore.py` (`+99/-0`).
- **Production code (`qubesadmin/backup/restore.py`)**:
  - `if not self.options.verify_only: self._restore_deferred_features(restore_info)` runs strictly after `_restore_vm_data()`, `if self.canceled:`, and `if extract_error is not None:`.
  - `_restore_deferred_features()` guards `if not new_vm or isinstance(vm_info, self.Dom0ToRestore): continue`. Confirmed across `restore.py` that `restored_vm` starts as `None` (line 925) and is assigned only at line 2159 for VMs with `vm_info.vm` and `vm_info.good_to_go` (or `dom0`, excluded by `Dom0ToRestore`).
  - `_restore_vms_metadata()` defers `preload-dispvm-max` and skips qubesd-managed runtime features `('preload-dispvm', 'preload-dispvm-in-progress', 'preload-dispvm-completed')`, while restoring `preload-dispvm-delay` in Pass 2 before deferred `preload-dispvm-max` in Pass 5.
  - `_restore_feature()` mirrors `_restore_property()` with matching type annotations and error logging, so `QubesDaemonAccessError` in paranoid mode logs cleanly without aborting restore.
  - Added Python lines > 80 chars: **0**.

### Tests, Negative Arm, and 5 Non-Tautology Mutation Tests — PASS
- **HEAD `unittest discover -s qubesadmin/tests/backup -p '*.py' -v`**: **Ran 53 tests in 0.061s — OK (skipped=20)** (`rc=0`).
- **HEAD targeted suites** (`qubesadmin.tests.backup.dispvm`, `qubesadmin.tests.backup.restore`, `qubesadmin.tests.tools.qvm_backup_restore`): **Ran 40 tests in 0.060s — OK** (`rc=0`).
- **Commit 1 only (`67711d43`, temp clone)**: `unittest discover -s qubesadmin/tests/backup -p '*.py'` -> **OK (skipped=20)** (`rc=0`).
- **Negative arm** (base `e25f8150ed` + Commit 2 tests, temp clone): `FAILED (failures=3, errors=1)`:
  - `test_024` FAIL (`['feature:preload-dispvm-max', 'data'] != ['data', 'feature:preload-dispvm-max']` — cleanly tests observable ordering via `ObservedDict`, no private-method patch).
  - `test_026` ERROR (`AttributeError: 'BackupRestore' object has no attribute '_restore_deferred_features'`).
  - `test_027` FAIL (runtime `preload-dispvm*` features were written).
  - `test_028` FAIL (`['feature:preload-dispvm-max'] != []`).
- **Targeted mutation tests on HEAD (temp clone — all 5 new tests proven non-tautological)**:
  1. Delete `if not self.options.verify_only:` at `restore.py:2051` -> **`test_025_preload_feature_not_restored_in_verify_only` FAILS** (`AssertionError: Lists differ: ['feature:preload-dispvm-max'] != []`).
  2. Delete `isinstance(vm_info, self.Dom0ToRestore)` at `restore.py:2082` -> **`test_026_preload_feature_not_restored_for_dom0` FAILS** (`AssertionError: 'preload-dispvm-max' unexpectedly found in {'preload-dispvm-max': '1'}`).
  3. Delete runtime `preload-dispvm*` skip at `restore.py:2192-2194` -> **`test_027_runtime_preload_features_skipped` FAILS**.
  4. Move `_restore_deferred_features()` before `if extract_error is not None:` -> **`test_028_preload_feature_not_restored_on_extract_error` FAILS** (`AssertionError: Lists differ: ['feature:preload-dispvm-max'] != []`).
  5. Delete `if feature == 'preload-dispvm-max': continue` in metadata pass -> **`test_024` and `test_028` FAIL**.

### Lint & `style-check` on `repo-client` — PASS
- **`pylint --extension-pkg-whitelist=rpm,lxml qubesadmin/backup/restore.py qubesadmin/tests/backup/restore.py`**: **`10.00/10`** (0 messages, both `/usr/local/bin/pylint` and venv `pylint`).
- **`style-check --kind commit-msg --repo QubesOS/qubes-core-admin-client`**:
  - Commit 1 (`67711d43`): `0 failures, 1 warnings` (`WARN prefix: 'backup:'`, 49 chars).
  - Commit 2 (`0181e375`): `0 failures, 0 warnings` (37 chars).
- **`style-check --kind shape --repo QubesOS/qubes-core-admin-client --base e25f8150ed9631953c43d79fd1939bcd8ce3d510`**:
  - `0 failures, 4 warnings`:
    - `WARN size: 37 changed non-test code lines (above 30, C3.1)`
    - `WARN test-ratio: 83 test code lines for 19 non-test lines (4.4, C4.3)`
    - `WARN same-stmt: qubesadmin/backup/restore.py:2051 if not self.options.verify_only: (C3.7)`
    - `WARN same-stmt: qubesadmin/backup/restore.py:2079 for vm_info in restore_info.values(): (C3.7)`
  - All 4 warnings have concrete one-sentence justifications in `SUMMARY.md`, and both round-2 `test-copy` warnings are eliminated.

---

## 4. Five Removal-Only Shape Questions (`qubes-code-quality` C5.5)

### `repo-client` (tree `30daf2fe65884a0ac094dac0bfc97a2a17095a8b`)
1. **Smallest change that fixes the symptom, and whether the diff does only that**: Yes. Only `qubesadmin/backup/restore.py` (`+32/-5`) and `qubesadmin/tests/backup/restore.py` (`+99/-0`) change, touching strictly deferred `preload-dispvm-max` restore and skipping runtime `preload-dispvm*` features.
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing**: `BackupRestore` in `qubesadmin/backup/restore.py` owns restore-pass sequencing; feature writes share `_restore_feature()`; paranoid-mode blocking is owned exclusively by `QubesOS/qubes-core-admin` with zero client-side duplication.
3. **Existing helper, constant, or fixture that already does part of it, and what was searched**: Searched `qubesadmin/backup/restore.py`, `qubesadmin/backup/dispvm.py`, `qubesadmin/app.py`, `qubesadmin/tests/backup/restore.py`, and all `preload` references across `repo-client`. `_restore_feature()` matches `_restore_property()`; tests extend `TC_00_BackupRestore` directly.
4. **Hunks, branches, and tests to delete**: None.
5. **Changes beyond the bug**: None.
- **Shape verdict (`repo-client`)**: **`ship`**

### `repo-admin` (tree `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`)
1. **Smallest change that fixes the symptom, and whether the diff does only that**: For the final tree content, yes — 2 `deny` lines in `85-admin-backup-restore.policy` plus 7 lines in `qubes/vm/mix/dvmtemplate.py` (including `assert isinstance(self, qubes.vm.BaseVM)` for mypy) and 13 test lines in `qubes/tests/vm/mix/dvmtemplate.py`. However, the commit split is broken (Commit 1 includes the test file).
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing**: `qubes-core-admin` owns paranoid-mode policy (`85-admin-backup-restore.policy:19-20`) and preload gating (`DVMTemplateMixin.on_domain_preload_dispvm_used` line 550 and `can_preload` line 724).
3. **Existing helper, constant, or fixture that already does part of it, and what was searched**: Searched `qubes/vm/mix/dvmtemplate.py`, `qubes/ext/backup_restore.py`, `qubes-rpc-policy/85-admin-backup-restore.policy`, and `qubes/tests/vm/mix/dvmtemplate.py`. Reuses the exact `"backup-restore-in-progress"` tag convention and `TC_00_DVMTemplateMixin`.
4. **Hunks, branches, and tests to delete**: Remove the `qubes/tests/vm/mix/dvmtemplate.py` hunk from Commit 1 and move the complete 13-line test addition (at the final post-`test_013` position) into Commit 2. Nothing to delete from the final tree itself.
5. **Changes beyond the bug**: Commit 1 contains test changes that belong in Commit 2; Commit 2 is a pure move with a misleading commit message.
- **Shape verdict (`repo-admin`)**: **`resplit` (final tree content is `ship`-ready; fix Commit 1 / Commit 2 separation before shipping)**

---

## 5. Required Fix Before Final Sign-Off

- **`repo-client`**: None. Ready to **`SHIP`** on exact tree `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` (pair PR description with `Requires:` link to the `qubes-core-admin` PR).
- **`repo-admin`**:
  1. Re-split the two commits cleanly onto `8e45f31d`:
     - **Commit 1** (`backup: do not preload disposables during restore`): ONLY `qubes-rpc-policy/85-admin-backup-restore.policy` and `qubes/vm/mix/dvmtemplate.py` (**zero test files**; verify `git show --stat HEAD~1` shows 2 files and `pytest` on Commit 1 runs **15 passed**).
     - **Commit 2** (`tests: cover preload skipped during backup restore`): ONLY `qubes/tests/vm/mix/dvmtemplate.py` (+13 lines total, with `test_014_dvm_preload_skips_restore_in_progress` placed after `test_013_dvm_preload_get_treshold`; `pytest` runs **16 passed**).
     - Note: the final `HEAD^{tree}` remains `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` with zero code changes!
  2. Re-export `patches-admin/` (`0001` = 2 non-test files only; `0002` = `qubes/tests/vm/mix/dvmtemplate.py` +13 lines only), verify `git am` replay parity, and update `SUMMARY.md` with the new commit SHAs.
