# Round-2 Independent Cross-Family Review: outer backup archive symlinks

Independent security and code review of the round-2 fix in `QubesOS/qubes-core-admin-client` for the outer backup archive symlink finding. The review was read-only and did not modify the target repository.

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Fix commit | `ebed211b3954764509c6e79cc035c4e66c45b7c0` |
| Test commit | `d66715df187947100c4ddd22999ca1f38331c560` |
| `HEAD^{tree}` | `d4deed3882ce642231a2415e6d04417b9d084d67` |
| Author | Claude Sonnet 5.6 (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`) |
| Reviewer | Gemini 4 Carbon |
| Verdict | `CHANGES_NEEDED` (shrink) |

## Summary

All four round-1 blocking defects in `qubesadmin/backup/restore.py` are fixed and were verified against tree `d4deed3882ce642231a2415e6d04417b9d084d67`. The checks covered the live concurrent tar-versus-scrypt race, the tar keep-old-files clobber case, the scrypt syscall trace, FIFO rejection, symlinked backup headers, and the slow compatibility suite.

One deterministic test defect blocks upstream CI. Two new tests call `os.makedirs('/backup', exist_ok=True)` on the root filesystem and fail for any non-root user. Upstream GitLab CI runs the test job as `gitlab-runner`, and RPM and Debian package builds also run tests without root. The defect passed locally only because the tests ran as `uid=0`, which created `/backup` on the build host and left temporary directories behind outside the test cleanup.

| ID | Severity | Finding | Status |
|---|---|---|---|
| R2-1 | Blocking | `test_044` and `test_045` create `/backup` at the filesystem root and fail for non-root users | Open |
| R1-1 | Blocking | Concurrent tar-versus-scrypt race and tar clobber | Fixed |
| R1-2 | Blocking | Multi-file v2/v3 restore, unselected VM HMAC symlink, flush order | Fixed |
| R1-3 | Blocking | Path edge cases, symlinks, directories, and FIFOs | Fixed |
| R1-4 | Blocking | `allow_none=True` header retrieval | Fixed |

## Blocking finding

`test_044_restore_unselected_vm_hmac_symlink_rejected` and `test_045_restore_paths_without_regular_file_rejected` pass `'/backup/location'` to the restore helpers in `qubesadmin/tests/backup/restore.py`. The helpers set `tmpdir` to `os.path.dirname(archive_path)`, which resolves to `'/backup'`. The restore constructor then calls `os.makedirs('/backup', exist_ok=True)` and `tempfile.mkdtemp(dir='/backup')` at the filesystem root.

Reproduced as non-root user `nobody`:

```text
ERROR: test_044_restore_unselected_vm_hmac_symlink_rejected
  File ".../qubesadmin/tests/backup/restore.py", line 408, in test_044_restore_unselected_vm_hmac_symlink_rejected
    restore = self.restore_v3('/backup/location')
  File ".../qubesadmin/backup/restore.py", line 996, in __init__
    os.makedirs(tmpdir, exist_ok=True)
PermissionError: [Errno 13] Permission denied: '/backup'

ERROR: test_045_restore_paths_without_regular_file_rejected
  File ".../qubesadmin/tests/backup/restore.py", line 425, in test_045_restore_paths_without_regular_file_rejected
    restore = self.restore_v4('/backup/location')
  File ".../qubesadmin/backup/restore.py", line 996, in __init__
    os.makedirs(tmpdir, exist_ok=True)
PermissionError: [Errno 13] Permission denied: '/backup'

Ran 16 tests in 7.683s - FAILED (errors=2)
```

The minimal fix is to pass `tmpdir=os.path.dirname(self.restore.tmpdir)` in `restore_v4()`, `restore_v3()`, and `test_046_restore_symlinked_header_rejected()`. Every temporary restore directory then lives inside the test's `TemporaryDirectory` and is writable by non-root users.

## Recommended cleanups

1. Delete the unused `v4_archive_entries` helper in `qubesadmin/tests/backup/restore.py`. It still runs `scrypt_encrypt` for `backup-header` eight times in tests that mock the header out. `write_v4_archive` can call `self.write_archive(entries, archive_path)` directly.
2. Replace the fixed `time.sleep(1.5)` in `check_symlink_race` with a deterministic wait on `restore.processes_to_kill_on_cancel[-1].wait(timeout=5)`. This removes timing luck and shortens the run by about three seconds.
3. Check `os.path.isabs(dirname)` and `'..'` inside `_open_dir_in_tmpdir` so `_open_in_tmpdir` and `_unlink_in_tmpdir` are safe even when called directly. Move the `backup-header.dec` unlink into `_verify_hmac`'s `finally` block so it runs when the HMAC comparison fails.

## Verification

### Tree identity and patch replay

- `git rev-parse HEAD` returned `d66715df187947100c4ddd22999ca1f38331c560`.
- `git rev-parse HEAD^{tree}` returned `d4deed3882ce642231a2415e6d04417b9d084d67`.
- Applying both exported patches onto `e25f8150ed9631953c43d79fd1939bcd8ce3d510` reproduced the same tree with no diff.
- Commit 1 touches only `qubesadmin/backup/restore.py` (`+194 / -86`). Commit 2 touches only `qubesadmin/tests/backup/restore.py` (`+287 / -0`). Both commits have the expected author and no `Co-authored-by` trailer.

### Round-1 fixes

| Area | Check | Result |
|---|---|---|
| Concurrent tar-versus-scrypt race | Crafted archives with a late symlink, under `verify_only` true and false | Rejected, sentinel unchanged |
| Tar clobber | v3 and v4 archives with a second forged regular member | Rejected, forged payload not written |
| scrypt output path | `strace -f -e trace=execve,openat,unlinkat` | `scrypt` reads `/proc/self/fd/3` and writes only to stdout |
| Multi-file restore | v3 archive with three files and an unselected VM | All selected files restored |
| Unselected VM HMAC symlink | Symlinked `.hmac` in iteration 1 and iteration 2 | Rejected, target unchanged |
| Flush order | Pipe delivering the file list with a delay before the file appears | Waits for `nextfile` before opening |
| Path edge cases | 15 inputs including `''`, `.`, `..`, absolute paths, symlinks, directories, and FIFOs | All raise `QubesException` in under 1 ms |
| Header retrieval | Symlinked `backup-header` and `backup-header.hmac`, plus a genuine headerless archive | Symlinks rejected, headerless archive still returns `None` |
| Slow compatibility suite | `ENABLE_SLOW_TESTS=1 DISABLE_SUPER_SLOW_TESTS=1` | `Ran 22 tests in 62.600s`, `OK (skipped=2)` |

## Lint and test results

- `pylint` on the two changed files scored `10.00/10`.
- `qubesadmin/tests/backup` as root: `Ran 55 tests in 7.737s`, `OK (skipped=20)`.
- `qubesadmin.tests.tools.qvm_backup_restore`: `Ran 9 tests in 0.009s`, `OK`.
- `qubesadmin.tests.backup.restore` as non-root `nobody`: `Ran 16 tests in 7.683s`, `FAILED (errors=2)`.
- Reverting only `qubesadmin/backup/restore.py` to the base commit while keeping the new tests fails with 4 failures and 11 errors.

## Removal-only review questions

1. What is the smallest change that fixes the symptom?
   The diff stays within outer-archive symlink and clobber protection. Each piece in `qubesadmin/backup/restore.py` is needed to close the concurrent race without regressions. About 115 of the 280 changed non-test lines come from re-indenting `_verify_hmac` inside a `try` block so descriptors close deterministically.
2. Who owns the state?
   `BackupRestore` owns `self.tmpdir`. Directory walking, leaf opening, and deletion live in `_open_dir_in_tmpdir`, `_open_in_tmpdir`, and `_unlink_in_tmpdir`. The tests should reuse the existing `TemporaryDirectory` instead of deriving `tmpdir` from the archive path.
3. Which existing helpers and fixtures were reused?
   `launch_proc_with_pty`, `launch_scrypt`, `HEADER_FILENAME`, `HMAC_MAX_SIZE`, `QubesException`, `TC_00_BackupRestore`, and `tar_archive`. The tests failed to reuse `setUp()`'s `TemporaryDirectory`, which caused the blocking finding.
4. What should be deleted or shrunk?
   Fix `restore_v4()`, `restore_v3()`, and `test_046()` to use `os.path.dirname(self.restore.tmpdir)`. Delete `v4_archive_entries()` and the fixed sleep in `check_symlink_race()`.
5. Are there changes beyond the bug?
   None in `qubesadmin/backup/restore.py`. Valid v3 and v4 backups behave the same as on the base commit.

After the test path fix is applied and verified under a non-root user, the branch is ready to ship.
