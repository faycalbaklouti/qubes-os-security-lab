# Round-3 Independent Cross-Family Review: outer backup archive symlinks

Independent security and code review of the final fix in `QubesOS/qubes-core-admin-client` for the outer backup archive symlink finding. The review was read-only and did not modify the target repository.

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Fix commit | `16b2c45ce1c63b77dc9f211ec1d5879171b6671c` |
| Test commit | `142e7714d1f2c96019c63e31ae24acd5abd08219` |
| `HEAD^{tree}` | `73499650b6c1710da7617d23dbc76aaab88fb8a5` |
| Author | Claude Sonnet 5.6 (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`) |
| Prior reviewer, rounds 1 and 2 | Gemini 4 Carbon |
| Round-3 reviewer | Gemini 4 Neon |
| Verdict | `SHIP` |

## Summary

Tree `73499650b6c1710da7617d23dbc76aaab88fb8a5` passes independent security, functional, non-root CI, lint, and review checks with no blocking code or test defects. All round-1 security fixes remain intact, the round-2 non-root test failure is fixed, and the three round-2 cleanups are complete.

| Check | Result |
|---|---|
| `qubesadmin.tests.backup.restore` as non-root `nobody` | `Ran 16 tests in 1.265s`, `OK` |
| `strace` syscalls touching `/backup` | 0 |
| `qubesadmin/tests/backup/` as `nobody` | `Ran 55 tests in 1.212s`, `OK (skipped=20)` |
| `ENABLE_SLOW_TESTS=1 DISABLE_SUPER_SLOW_TESTS=1` compatibility suite | `Ran 22 tests in 61.475s`, `OK (skipped=2)` |
| `pylint` on the two changed files | `10.00/10` |
| Reverting the fix while keeping the new tests | `Ran 16 tests in 1.261s`, `FAILED (failures=4, errors=11)` |

## Round-2 fixes confirmed

- The non-root test failure is fixed. `restore_v4()`, `restore_v3()`, and `test_046_restore_symlinked_header_rejected()` pass `tmpdir=os.path.dirname(self.restore.tmpdir)` instead of `os.path.dirname(archive_path)`. `/backup` does not exist before or after the test runs.
- The unused `v4_archive_entries` helper and its eight unused `scrypt_encrypt` calls are removed. `write_v4_archive()` calls `self.write_archive(entries, archive_path)` directly.
- The fixed `time.sleep(1.5)` in `check_symlink_race` is replaced by `restore.processes_to_kill_on_cancel[-1].wait(timeout=5)`. The restore test file no longer imports `time`, and its runtime dropped from about 7.7 seconds to 1.26 seconds.
- `_open_dir_in_tmpdir()` now rejects absolute paths and `'..'` components. `_verify_hmac()` closes `dec_fd` and unlinks `backup-header.dec` in its `finally` block even when the HMAC comparison fails.

## Security re-checks

| Area | Check | Result |
|---|---|---|
| Concurrent tar-versus-scrypt race | Crafted archive with a late symlink, under `verify_only` true and false | Rejected, sentinel unchanged |
| Tar clobber | Forged second regular member in the archive | Rejected, forged payload not written |
| scrypt output path | `strace -f -e trace=execve,openat,unlinkat` on `_verify_and_decrypt` | Reads `/proc/self/fd/4`, writes only to stdout, no `./-` file |
| FIFO rejection | FIFO entry for `backup-header` and for a chunk | Rejected immediately, no hang |
| Symlinked header | Symlinked `backup-header` and `backup-header.hmac` | Rejected without the headerless fallback |
| Headerless archive | Genuine archive with only `qubes.xml.000` | `allow_none=True` still returns `None` |
| Corrupt encrypted chunk | Corrupt `.enc` input to `_verify_and_decrypt` | `QubesException`, 0 leaked descriptors, output unlinked |

## Tree identity and patch replay

- `git rev-parse HEAD` returned `142e7714d1f2c96019c63e31ae24acd5abd08219`.
- `git rev-parse HEAD^{tree}` returned `73499650b6c1710da7617d23dbc76aaab88fb8a5`.
- Applying both exported patches onto `e25f8150ed9631953c43d79fd1939bcd8ce3d510` reproduced the same tree with no diff.
- Commit 1 touches only `qubesadmin/backup/restore.py` (`+198 / -86`). Commit 2 touches only `qubesadmin/tests/backup/restore.py` (`+275 / -0`). Both commits have the expected author and no `Co-authored-by` trailer.
- No added line exceeds the 80 column limit in `.pylintrc`.

## Lint, tests, and commit messages

- `pylint` on the two changed files scored `10.00/10`. The full package has no findings in the changed files, only pre-existing missing-dependency messages in untouched files.
- `qubesadmin.tests.backup.dispvm`: `Ran 17 tests in 0.008s`, `OK`.
- `qubesadmin.tests.tools.qvm_backup`: `Ran 11 tests in 0.029s`, `OK`.
- `qubesadmin.tests.tools.qvm_backup_restore`: `Ran 9 tests in 0.006s`, `OK`.
- Both commit messages pass the commit message style check with 0 failures and 0 warnings.

## Minor observation

In `_verify_and_decrypt()`, the `except OSError` block around `launch_scrypt()` would not close the input and output descriptors or unlink the output if `launch_scrypt()` raised `QubesException`. In practice `scrypt 1.3.2` prompts before inspecting its input, an unexpected prompt aborts immediately, and corrupt input leaves no leaked descriptors. This is not worth changing the reviewed tree for.

## Removal-only review questions

1. What is the smallest change that fixes the symptom?
   Yes. The diff stays within outer-archive symlink and clobber protection. Every piece, including `tar -ixvk`, the directory-descriptor helpers, the descriptor-piped `scrypt` call, the per-iteration `hmacfile` reset, and strict header checks, is needed to close the concurrent race without breaking v2, v3, or v4 restores.
2. Who owns the state?
   `BackupRestore` owns `self.tmpdir`. Path checks and directory walking live in `_open_dir_in_tmpdir()`, leaf opening in `_open_in_tmpdir()`, and deletion in `_unlink_in_tmpdir()`. The one small overlap is checking `isabs` and `'..'` in both `_open_in_tmpdir()` and `_open_dir_in_tmpdir()`, which rejects a leaf `'..'` before splitting.
3. Which existing helpers and fixtures were reused?
   `launch_proc_with_pty`, `launch_scrypt`, `HEADER_FILENAME`, `HMAC_MAX_SIZE`, `QubesException`, `TC_00_BackupRestore`, `tar_archive`, and `setUp()`'s `TemporaryDirectory`.
4. What should be deleted or shrunk?
   None remaining for tree `73499650b6c1710da7617d23dbc76aaab88fb8a5`. All round-2 shrink items are removed.
5. Are there changes beyond the bug?
   None. Valid v2, v3, and v4 backups, encrypted or unencrypted, compressed or uncompressed, single or multi-file, with `verify_only` on or off, behave the same as on the base commit.

Final verdict: `SHIP` for tree `73499650b6c1710da7617d23dbc76aaab88fb8a5`.
