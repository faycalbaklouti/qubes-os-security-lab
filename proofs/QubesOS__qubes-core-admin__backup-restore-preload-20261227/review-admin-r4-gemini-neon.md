# Round-4 Independent Final Check — R5-03 `repo-admin` (`QubesOS/qubes-core-admin`)

- **Author model:** Claude Sonnet 5.6
- **Reviewer model:** Gemini 4 Neon (strict read-only final check)
- **Repository:** `/tmp/deep-races-20261227/fix-r5-03-backup-preload/repo-admin` (`QubesOS/qubes-core-admin`, branch `fix/backup-restore-no-preload`)
- **Base commit:** `8e45f31d198d5e70a991e77ab38395ea60424ada`
- **Commit 1:** `0921b300279b336c0a6b8f1cb85456c08b22d13a` (`tree` `a51eb3358fa615de391acde3231d979ab6080d98`)
- **Commit 2 (`HEAD`):** `ff2cc31cee1f920ae4b3cd33b6b570ddd995af31` (`HEAD^{tree}` `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`)
- **Verdict:** **`SHIP`** (Shape verdict C5.5: **`ship`**; push only tree `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`)
- **Companion repo (`repo-client`):** Already received **`SHIP`** in round 3 (`HEAD^{tree}` `30daf2fe65884a0ac094dac0bfc97a2a17095a8b`).

---

## Verification Summary

All round-3 commit-split blockers are resolved. Every check was run read-only using isolated temporary clones (`PYTHONDONTWRITEBYTECODE=1`); `repo-admin` was neither modified nor pushed (`git status --porcelain=v1 --untracked-files=all` empty).

### 1. Commit 1 (`0921b300279b336c0a6b8f1cb85456c08b22d13a`) — PASS
- **Subject:** `backup: do not preload disposables during restore`
- **Parent:** `8e45f31d198d5e70a991e77ab38395ea60424ada`
- **Tree:** `a51eb3358fa615de391acde3231d979ab6080d98`
- **Files touched (C4.7 compliant — zero test files):**
  - `qubes-rpc-policy/85-admin-backup-restore.policy` (`+4/-1`)
  - `qubes/vm/mix/dvmtemplate.py` (`+7/-0`)
  - `style-check --kind shape` on Commit 1 alone confirms `INFO test-ratio: 0 test code lines for 4 non-test lines` (`0 failures, 1 warnings`).
- **Author/committer:** `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` or `Signed-off-by` trailers.
- **`pytest -p no:cacheprovider -v qubes/tests/vm/mix/dvmtemplate.py`:** **`15 passed`** (`rc=0`, 15 items collected, all passed).
- **CI `mypy` (`/tmp/rev-core-admin-1011-20261226/venv/bin/mypy --cache-dir=/dev/null --ignore-missing-imports --exclude tests/ qubes`):** **0 errors in `qubes/vm/mix/dvmtemplate.py`** (only the 3 pre-existing errors also present on base `8e45f31d`: `qubes/vm/dispvm.py:803`, `qubes/ext/pci.py:46`, `qubes/tools/qubesd.py:33`).

### 2. Commit 2 / `HEAD` (`ff2cc31cee1f920ae4b3cd33b6b570ddd995af31`) & `git am` Replay — PASS
- **Subject:** `tests: cover preload skipped during backup restore`
- **Parent:** `0921b300279b336c0a6b8f1cb85456c08b22d13a`
- **Exact tree:** `git rev-parse HEAD^{tree}` == `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` (MATCH).
- **Files touched:** ONLY `qubes/tests/vm/mix/dvmtemplate.py` (`+13/-0`: 2 assertions in `test_010_dvm_preload_can` + 11 lines for `test_014_dvm_preload_skips_restore_in_progress` placed after `test_013_dvm_preload_get_treshold`).
- **Author/committer:** `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` or `Signed-off-by` trailers.
- **`pytest -p no:cacheprovider -v qubes/tests/vm/mix/dvmtemplate.py`:** **`16 passed`** (`rc=0`, 16 items collected, all passed).
- **Negative arm (base `8e45f31d` + Commit 2 test diff):** **`2 failed, 14 passed`** (`test_010_dvm_preload_can` fails `AssertionError: True is not false`; `test_014_dvm_preload_skips_restore_in_progress` fails `Expected 'from_appvm' to not have been called. Called 2 times.`).
- **CI `mypy` on `HEAD`:** 0 errors in `qubes/vm/mix/dvmtemplate.py` (exact same 3 pre-existing base errors).
- **Lint & style checks on `HEAD`:**
  - `black -l80 --check qubes/vm/mix/dvmtemplate.py qubes/tests/vm/mix/dvmtemplate.py`: PASS (`2 files would be left unchanged`).
  - `pylint qubes/vm/mix/dvmtemplate.py qubes/tests/vm/mix/dvmtemplate.py`: `10.00/10` (`0` messages).
  - `style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: Commit 1 `0 failures, 1 warnings` (`WARN prefix: 'backup:'`); Commit 2 `0 failures, 0 warnings`.
  - `style-check --kind shape --repo QubesOS/qubes-core-admin --base 8e45f31d198d5e70a991e77ab38395ea60424ada`: `0 failures, 1 warnings` (`WARN same-stmt: qubes/vm/mix/dvmtemplate.py:723 assert isinstance(self, qubes.vm.BaseVM)`, justified in `SUMMARY.md`).
- **`git am` replay parity (`/tmp/deep-races-20261227/fix-r5-03-backup-preload/patches-admin/` onto `8e45f31d198d5e70a991e77ab38395ea60424ada`):**
  - `0001-backup-do-not-preload-disposables-during-restore.patch`: `rc=0`, touches only `qubes-rpc-policy/85-admin-backup-restore.policy` (`+4/-1`) and `qubes/vm/mix/dvmtemplate.py` (`+7/-0`), reproduces exact Commit 1 tree `a51eb3358fa615de391acde3231d979ab6080d98` (MATCH).
  - `0002-tests-cover-preload-skipped-during-backup-restore.patch`: `rc=0`, touches only `qubes/tests/vm/mix/dvmtemplate.py` (`+13/-0`), reproduces exact `HEAD` tree `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` (MATCH).

### 3. `SUMMARY.md` Consistency — PASS
- `SUMMARY.md` matches actual `repo-admin` base (`8e45f31d`), branch (`fix/backup-restore-no-preload`), Commit 1 SHA (`0921b300279b336c0a6b8f1cb85456c08b22d13a` / `0921b300`), Commit 2 SHA (`ff2cc31cee1f920ae4b3cd33b6b570ddd995af31` / `ff2cc31c`), `HEAD^{tree}` (`f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`), `15 passed` (Commit 1) / `16 passed` (HEAD) test counts, patch filenames, and `repo-client` SHAs/tree. No stale round-3 commit SHAs (`4c3601df`, `71e55cc5`) remain.

---

## Five Removal-Only Shape Questions (`qubes-code-quality` C5.5)

1. **Smallest change that fixes the symptom, and whether the diff does only that:** Yes — 2 `deny` lines (plus 2 comment lines) in `qubes-rpc-policy/85-admin-backup-restore.policy`, 7 lines in `qubes/vm/mix/dvmtemplate.py` in Commit 1, and 13 test lines in `qubes/tests/vm/mix/dvmtemplate.py` in Commit 2.
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing:** `QubesOS/qubes-core-admin` owns paranoid-mode policy (`85-admin-backup-restore.policy`) and preload gating (`DVMTemplateMixin.on_domain_preload_dispvm_used` and `can_preload` checking `"backup-restore-in-progress" in self.tags`).
3. **Existing helper, constant, or fixture that already does part of it:** Reuses the existing `"backup-restore-in-progress"` tag convention, `assert isinstance(self, qubes.vm.BaseVM)` type-narrowing pattern used across `DVMTemplateMixin`, and `TC_00_DVMTemplateMixin`.
4. **Hunks, branches, and tests to delete:** None.
5. **Changes beyond the bug:** None.

**Final Verdict:** **`SHIP`** (exact tree `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`).
