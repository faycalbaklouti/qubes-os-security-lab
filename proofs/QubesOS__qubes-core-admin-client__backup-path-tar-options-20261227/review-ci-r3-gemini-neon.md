# Independent Cross-Family Code & Shape Review (Round 3 — CI Non-Root Test Fix) — `QubesOS/qubes-core-admin-client#573`

- **Verdict:** **`SHIP`** (shape verdict: **`ship`** for exact `HEAD^{tree}` `c253df23f9d1814a705e4d59ca25b9bc9bd7dce7`)
- **Author:** `Claude Sonnet 5.6 / 5.5`
- **Reviewer:** `Gemini 4 Neon` (independent cross-family read-only review)
- **Repository:** `/tmp/deep-races-20261227/fix-r5-02-backup-tar/repo` (`QubesOS/qubes-core-admin-client`, branch `fix/backup-path-tar-options`)
- **Base Commit:** `e25f8150ed9631953c43d79fd1939bcd8ce3d510`
- **Commit 1 (`HEAD~1`):** `88de8bb38e093eefef942ee54f4ddbf3699b54e6` (`Reject unsafe backup paths and tar options`), tree `608719b5a5a0d12ff1f91ab3719bc137d71f14ff`
- **Commit 2 (`HEAD`):** `1f8587562e63c8796a857dec6b3552071b0538ad` (`tests: check backup-path validation and tar arguments`), tree `c253df23f9d1814a705e4d59ca25b9bc9bd7dce7`
- **Guides Read:** `guide read: qubes-core-admin-client 2026-12-27` (`qubes-code-quality/SKILL.md`, `references/repos/qubes-core-admin-client.md`)

## Summary

`SHIP` for exact `HEAD^{tree}` `c253df23f9d1814a705e4d59ca25b9bc9bd7dce7`.

1. **Commit 1 unchanged:** `git rev-parse HEAD~1^{tree}` is `608719b5a5a0d12ff1f91ab3719bc137d71f14ff`, matching the previously approved production tree (`88de8bb38e093eefef942ee54f4ddbf3699b54e6`). Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` with no `Co-authored-by` trailer.
2. **Commit 2 non-root CI fix is minimal and idiomatic:** The only delta from round-2 `d9639bbdc6` is 3 lines in `tar_dir_archive()` (`qubesadmin/tests/backup/restore.py:57-59`) setting `info.mode = 0o755` on the synthetic `tarfile.DIRTYPE` member (`dirname + '/.'`) with a concise two-line comment explaining why. Python's `tarfile.TarInfo` defaults `mode` to `0o644`; when GNU `tar` extracts `vm1/.` as non-root (`gitlab-runner`), `0o644` strips the directory search bit (`+x`), causing `PermissionError` in `handle_dir()` and `os.remove(filename)`. Setting `0o755` preserves owner `rwx` under both `umask 0022` and `umask 0077` while leaving regular file entries at `0o644`.
3. **Patch and `git am` equivalence verified:** Both files under `/tmp/deep-races-20261227/fix-r5-02-backup-tar/patches/` are byte-identical to `git format-patch HEAD~2..HEAD` (`0001` sha256 `cd962a19a0f7e3943d7ace74b9452da250c03b53eef3fbc2611433804c92d099`; `0002` sha256 `63db5119f9f8d50f72bda45d5a41e0d2f48304fae669a07f770211cd3f240170`). Applying both via `git am --committer-date-is-author-date` onto `e25f8150ed9631953c43d79fd1939bcd8ce3d510` in a clean scratch clone reproduced exact Commit 1 (`88de8bb38e`, tree `608719b5a5a0d12ff1f91ab3719bc137d71f14ff`) and exact `HEAD` (`1f8587562e`, tree `c253df23f9d1814a705e4d59ca25b9bc9bd7dce7`).

## Independent Verification Results (Read-Only Scratch Clones)

All runtime checks ran in isolated scratch clones under `su -s /bin/sh nobody` with `PYTHONDONTWRITEBYTECODE=1` and `PYTHONPATH=.:test-packages`; the target repo remained untouched (`git --no-optional-locks status --ignored --porcelain` empty).

- **Pre-fix non-root failure reproduced (scratch copy with `info.mode = 0o755` removed, `nobody`, `umask 0022`):** `Ran 19 tests in 0.130s — FAILED (failures=1, errors=2)` (`test_044_tar2_member_separator` `PermissionError` on `vm1/..000`, `test_045_tar2_compressed` `name='vm1/..000'` `AssertionError: True is not false`, `test_049_handle_dir_refusal_exitcode` `Permission denied: 'private.img'` / `FileNotFoundError: '.../imported'`).
- **3-arm test verification (`nobody`):**
  - **Arm 1 (Base `e25f8150ed` + Commit 2 `qubesadmin/tests/backup/restore.py`):** `Ran 19 tests in 60.129s — FAILED (failures=9, errors=1)`. Fails on all 9 regression tests (`test_040`, `test_041`, `test_043`, `test_044`, both `test_045` subTests, `test_046`, `test_047`, `test_048` `IsADirectoryError`, `test_049` FIFO hang timeout) for the actual bugs, with zero `PermissionError`; `test_042_valid_backup_path` passes.
  - **Arm 2 (`HEAD~1` alone, `qubesadmin/tests/backup`):** `Ran 48 tests in 0.085s — OK (skipped=20)`.
  - **Arm 3 (`HEAD`):**
    - `qubesadmin.tests.backup.restore` (`nobody`, `umask 0022`): `Ran 19 tests in 0.099s — OK`.
    - `qubesadmin.tests.backup.restore` (`nobody`, `umask 0077`): `Ran 19 tests in 0.108s — OK`.
    - `qubesadmin.tests.backup.restore` (`nobody`, 5 consecutive runs): `5/5 OK`.
    - `qubesadmin.tests.backup.restore` (`root`): `Ran 19 tests in 0.097s — OK`.
    - `discover -s qubesadmin/tests/backup -p '*.py'` (`nobody`): `Ran 58 tests in 0.130s — OK (skipped=20)` (pre-existing `ENABLE_SLOW_TESTS`-gated compatibility skips).
    - `qubesadmin.tests.tools.qvm_backup_restore` (`nobody`): `Ran 9 tests in 0.008s — OK`.
- **`pylint` (`PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -B -m pylint --extension-pkg-whitelist=rpm,lxml ...`):**
  - `qubesadmin/tests/backup/restore.py`: `10.00/10` (`0` errors, `0` warnings, `0` duplicated lines).
  - All 5 touched files (`__init__.py`, `core2.py`, `core3.py`, `restore.py`, `tests/backup/restore.py`): `10.00/10` (`0` errors, `0` warnings, `0` duplicated lines).
- **`style-check`:**
  - `--kind commit-msg --repo QubesOS/qubes-core-admin-client` on Commit 1 (`88de8bb38e`, 42-char subject): `result: 0 failures, 0 warnings`.
  - `--kind commit-msg --repo QubesOS/qubes-core-admin-client` on Commit 2 (`1f8587562e`, 53-char subject): `result: 0 failures, 0 warnings`.
  - `--kind shape --git /tmp/deep-races-20261227/fix-r5-02-backup-tar/repo --base e25f8150ed9631953c43d79fd1939bcd8ce3d510`:
    - `INFO tree: c253df23f9d1814a705e4d59ca25b9bc9bd7dce7`
    - `WARN size: 111 changed non-test code lines (above 30 needs a written reason, C3.1)` (unchanged from approved Commit 1: minimum change covering both XML parsers + shared validator, both `tar` argv builders, and `handle_dir()` safe `dir_fd` walk/unlink/rmtree)
    - `INFO test-ratio: 188 test code lines for 69 non-test lines` (`2.72 <= 3.0`)
    - `result: 0 failures, 1 warnings`

## Five Removal-Only Shape Questions (`qubes-code-quality` C5.5)

1. **Smallest change that fixes the symptom:** Yes. For this revision, `+3` lines (`info.mode = 0o755` + 2-line comment) in `tar_dir_archive()` is the exact minimal fix for the non-root `gitlab-runner` `PermissionError`. Commit 1 (`608719b5a5a0d12ff1f91ab3719bc137d71f14ff`) is unchanged.
2. **Owner of the state and duplication check:** Directory entry creation for synthetic whole-directory tar fixtures lives in one place: `tar_dir_archive()` (`qubesadmin/tests/backup/restore.py:52-70`). Production owners remain unchanged from round 2 (`validate_backup_path()` in `qubesadmin/backup/__init__.py:34-47`, `_open_dir()`/`handle_dir()` in `qubesadmin/backup/restore.py:478-545`, `tar2` `'--'` at `restore.py:751-752`, `tar1` `'--'` at `restore.py:1119`).
3. **Existing helpers/fixtures reused:** Reuses existing `TC_00_BackupRestore(qubesadmin.tests.QubesTestCase)`, `self.restore.tmpdir`, `tar_archive()`, `ExtractWorker3`, `QUEUE_FINISHED`, and `tarfile.DIRTYPE` in `qubesadmin/tests/backup/restore.py`.
4. **Hunks, branches, or tests to delete:** None required to ship. Non-blocking observation: the pre-existing `if isinstance(data, tuple):` branch in `tar_dir_archive()` (`qubesadmin/tests/backup/restore.py:63-66`, carried over from round 2) currently has no callers; harmless and does not warrant re-spinning Commit 2.
5. **Changes beyond the bug:** None.
