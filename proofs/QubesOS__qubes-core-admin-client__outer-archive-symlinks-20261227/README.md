# Reject symlinks in the outer backup archive

A local verify or restore in dom0 extracts the outer backup tar archive with GNU tar and no keep-old-files flag. A crafted unencrypted outer archive can place a symlink at the decrypted output path of a legitimate chunk. `scrypt` opens that output path by name, follows the symlink, and overwrites an arbitrary dom0 file owned by the invoking user with the decrypted chunk data. The overwrite happens even in a verify-only run that skips the dom0 home directory.

This folder holds the patches, logs, and reviews for `QubesOS/qubes-core-admin-client`.

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Fix commit | `16b2c45ce1c63b77dc9f211ec1d5879171b6671c` |
| Test commit | `142e7714d1f2c96019c63e31ae24acd5abd08219` |
| `HEAD^{tree}` | `73499650b6c1710da7617d23dbc76aaab88fb8a5` |
| OpenPGP signing key | `C639016166787AC6` |

## What changes

- GNU tar runs with the keep-old-files flag (short form `-k`).
- Archive files below the temporary directory are opened by walking each directory component through a directory file descriptor with no symlink following. Leaves are opened non-blocking and must pass a regular-file check. Deletion uses the same walk.
- Decrypted output is created exclusively and without symlink following, then passed to `scrypt` as its stdout, with the input read through `/proc/self/fd/<in_fd>`. The tool opens no output path, so the concurrent tar-versus-scrypt race cannot redirect the write.
- The v2/v3 HMAC filename resets on every loop iteration. Symlinked backup header files are rejected instead of entering the headerless v2 fallback.

## Live test on Qubes OS 4.3.2 dom0

Memory deduplication was off. The fix from `16b2c45ce1c6` was merged onto the shipped dom0 restore module without an RPM rebuild. The main branch was not run live in dom0.

| Package | Version |
|---|---|
| `python3-qubesadmin` | `4.3.35-1` |
| `tar` | `1.35-4` |
| `scrypt` | `1.3.3-1` |

| Step | Result |
|---|---|
| Before, `--verify-only --skip-dom0-home` | sentinel overwritten, 221 bytes |
| After, same archive | `vm18/private.img.000 in archive is not a regular file`, `rc=1` |
| Sentinel after fix | unchanged, `50b2cfb5...` |
| Normal compressed backup, `--verify-only` | passes, `rc=0` |
| Normal compressed backup, full restore | passes, `rc=0`, VM exists |

Before the fix, the sentinel's SHA-256 changed from `50b2cfb5...` to `05a5a6f3...`. After the fix it stayed `50b2cfb5...` with content `ORIGINAL_SENTINEL_CONTENT`.

Log: [live-qubes-4.3.2.log](live-qubes-4.3.2.log).

<details><summary>Live Qubes OS 4.3.2 decisive lines</summary>

```text
SENTINEL_BEFORE=50b2cfb5825da69a4263f7632e3eb422328f7e3c869102c4656bd9e6c5fc8c79  /tmp/ta-r701-sentinel.txt
qvm-backup-restore: error: Invalid file extension found in archive: vm18/private.img.000
BEFORE_SYMLINK_RC=1
SENTINEL_AFTER_BEFORE=05a5a6f3f0109d44b21e7ef22606da14ed47891174227507f62feec8afc6f4a5  /tmp/ta-r701-sentinel.txt
SENTINEL_SIZE_AFTER_BEFORE=221
SENTINEL_BEFORE_PATCHED=50b2cfb5825da69a4263f7632e3eb422328f7e3c869102c4656bd9e6c5fc8c79  /tmp/ta-r701-sentinel.txt
qvm-backup-restore: error: vm18/private.img.000 in archive is not a regular file
AFTER_SYMLINK_RC=1
SENTINEL_AFTER_PATCHED=50b2cfb5825da69a4263f7632e3eb422328f7e3c869102c4656bd9e6c5fc8c79  /tmp/ta-r701-sentinel.txt
ORIGINAL_SENTINEL_CONTENT
AFTER_NORM_VERIFY_RC=0
AFTER_NORM_RESTORE_RC=0
RESTORED_VM_CHECK_RC=0
FINAL_DOM0_RC=0
```

</details>

## Unit and compatibility tests

Run on the build host with `PYTHONPATH=test-packages`.

| Suite | Result |
|---|---|
| `qubesadmin.tests.backup.restore` as `nobody` | 16 tests, `OK` |
| `qubesadmin/tests/backup/` as `nobody` | 55 tests, `OK (skipped=20)` |
| `ENABLE_SLOW_TESTS=1` compatibility | 22 tests, `OK (skipped=2)` |
| `pylint` on changed files | `10.00/10` |

The 16 restore tests pass as non-root user `nobody`, and a syscall trace shows no access to `/backup`. The slow run sets `DISABLE_SUPER_SLOW_TESTS=1`, and its 2 skipped tests are the disk-fill tests that also skip on the base commit. Independent checks on the exact tree also rejected a live concurrent tar-versus-scrypt TOCTOU archive and a forged-file clobber archive. They also confirmed the decrypt tool writes only to standard output and creates no stray output file.

Logs: [tests-restore-nobody.log](tests-restore-nobody.log), [backup-suite-nobody.log](backup-suite-nobody.log), [slow-compat.log](slow-compat.log), [pylint.log](pylint.log).

<details><summary>Unit test decisive lines</summary>

```text
test_041_restore_symlink_rejected (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_041_restore_symlink_rejected) ... ok
test_042_restore_symlink_race_rejected (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_042_restore_symlink_race_rejected) ... ok
test_043_restore_valid_v3_multi_file (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_043_restore_valid_v3_multi_file) ... ok
test_044_restore_unselected_vm_hmac_symlink_rejected (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_044_restore_unselected_vm_hmac_symlink_rejected) ... ok
test_045_restore_paths_without_regular_file_rejected (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_045_restore_paths_without_regular_file_rejected) ... ok
test_046_restore_symlinked_header_rejected (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_046_restore_symlinked_header_rejected) ... ok
Ran 16 tests in 1.183s
OK
Ran 55 tests in 1.181s
OK (skipped=20)
Ran 22 tests in 61.520s
OK (skipped=2)
Your code has been rated at 10.00/10
```

</details>

## Code review

An independent cross-family review of tree `73499650b6c1710da7617d23dbc76aaab88fb8a5` verified that applying both patches onto the base commit reproduces the same tree, and checked the non-root test run, lint, and the security behavior. Earlier rounds reviewed the fix and tests and found the test paths and cleanup issues that are fixed in this tree. Final verdict: `SHIP`. See [code-review-r2.md](code-review-r2.md) and [code-review-r3.md](code-review-r3.md).

## Patches

- [Fix commit patch](0001-fix.patch)
- [Test commit patch](0002-tests.patch)

## Files

| File | Contents |
|---|---|
| [live-qubes-4.3.2.log](live-qubes-4.3.2.log) | Live dom0 run, before and after |
| [tests-restore-nobody.log](tests-restore-nobody.log) | Restore tests as `nobody` |
| [backup-suite-nobody.log](backup-suite-nobody.log) | Full backup test suite as `nobody` |
| [slow-compat.log](slow-compat.log) | Slow compatibility tests |
| [pylint.log](pylint.log) | `pylint` output |
| [code-review-r2.md](code-review-r2.md) | Independent code review, round 2 |
| [code-review-r3.md](code-review-r3.md) | Independent code review, round 3 |
| [Fix commit patch](0001-fix.patch) | Fix commit |
| [Test commit patch](0002-tests.patch) | Test commit |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Code and tests | Claude Sonnet 5.6 |
| Code review, rounds 1 and 2 | Gemini 4 Carbon |
| Code review, round 3 | Gemini 4 Neon |
| PR, issue, and proof text | Claude Sonnet 5.6 |
| Code review summaries | Claude Sonnet 5.6 |
| Text review | Gemini 4 Neon |

</details>

Written with AI assistance: code, tests, and text written by Claude Sonnet 5.6, code reviewed by Gemini 4 Carbon and Gemini 4 Neon, text reviewed by Gemini 4 Neon, without manual checks by hand.
