# Reject unsafe backup paths and tar options

The restore tool passes a backup's stored path to GNU tar as an argument, so a crafted backup path is treated as a tar option. The directory handler also opens extracted files without checking for symlinks, so a crafted inner archive can read or delete files outside the temporary directory. This folder holds the patches, logs, and review for `QubesOS/qubes-core-admin-client`.

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Fix commit | `88de8bb38e093eefef942ee54f4ddbf3699b54e6` |
| Test commit | `d9639bbdc66f23d012111fe2e51f67d9b8026676` |
| `HEAD^{tree}` | `9e70fcf994224ad8839f7a9436d7707e662a20f4` |
| OpenPGP signing key | `C639016166787AC6` |

The commits are signed at push time, which changes the commit hashes but not the `HEAD^{tree}` hash above.

## What changes

- The new backup path validation accepts only the Qubes backup path layouts: `vm<N>`, `dom0-home[/user]`, and the legacy appvms, servicevms, and vm-templates layout. Both XML parsers call it.
- Both tar invocations pass `--` after all flags, including the compression filter option.
- The directory handler walks path components from its base directory with `dir_fd`, refusing symlinks, and accepts only regular files. It also opens leaves without blocking and marks extraction failed when it refuses an entry.

## Live test on Qubes OS 4.3.2 dom0

Packages: python3-qubesadmin-4.3.35-1, tar-1.35-4, scrypt-1.3.3-1. Memory deduplication was off. The fix files from `88de8bb38e09` were overlaid directly in dom0, without an RPM rebuild, and `main` was not run live in dom0. The live dom0 runs covered `backup-path` values only. The symlink and non-regular-file cases for the directory handler ran in unit tests on the build host, not live in dom0.

| Step | Result |
|---|---|
| Before, `backup-path='--totals'` | GNU tar parsed `--totals` as an option and printed an error |
| After, same backup | `Invalid backup-path: '--totals'`, `rc=1` |
| Normal compressed backup, `--verify-only` | passes, `rc=0` |
| Normal compressed backup, full restore | passes, `rc=0`, VM exists |

A second run on unmodified Qubes OS 4.3.2 used a two-VM backup (`backup-path='--totals'` and `backup-path='vm1'`). Tar parsed `--totals` as an option and printed `Total bytes read: 30720`.

Logs: [live-qubes-4.3.2.log](live-qubes-4.3.2.log) and [live-2vm-totals.log](live-2vm-totals.log).

<details><summary>Live Qubes OS 4.3.2 decisive lines</summary>

```text
=== STEP 3: BEFORE (unmodified python3-qubesadmin-4.3.35-1) on backup-path='--totals' ===
qvm-backup-restore: error: unable to read the qubes backup file /tmp/ta-work/totals.qubes (2): b"tar: --occurrence is meaningless without a file list\nTry 'tar --help' or 'tar --usage' for more information.\n"
BEFORE_TOTALS_RC=1
qvm-backup-restore: error: Invalid backup-path: '--totals'
AFTER_TOTALS_RC=1
AFTER_NORM_VERIFY_RC=0
AFTER_NORM_RESTORE_RC=0
RESTORED_VM_CHECK_RC=0
FINAL_DOM0_RC=0
```

</details>

<details><summary>Two-VM --totals trace</summary>

```text
--- Case B: Two VMs (backup-path='--totals' + backup-path='vm1') ---
2026-12-27 09:52:35,353 [MainProcess restore._start_retrieval_process:1076] qubesadmin.backup: Run command ['tar', '-ixv', '--checkpoint=10000', '--checkpoint-action=exec=while [ $(stat -f --format=%a "/home/user/QubesIncoming/backup#restore/tmp0mt64hrh") -lt 128000 ]; do sleep 1; done', '--occurrence=1', '-C', '/home/user/QubesIncoming/backup#restore/tmp0mt64hrh', '--totals', 'vm1']
qvm-backup-restore: error: unable to read the qubes backup file /tmp/ta-caseB.qubes (2): b'tar: vm1: Not found in archive\nTotal bytes read: 30720 (30KiB, 532MiB/s)\ntar: Exiting with failure status due to previous errors\n'
RC_B=1
```

</details>

## Unit and compatibility tests

Run on the build host with `PYTHONPATH=test-packages`.

| Suite | Result |
|---|---|
| `qubesadmin/tests/backup/` | 58 tests, `OK (skipped=20)` |
| `qubesadmin.tests.backup.restore` on base | 9 failures, 1 error |
| `qubesadmin.tests.backup.restore` on HEAD | 19 tests, `OK` |
| `ENABLE_SLOW_TESTS=1` compatibility | 11 tests `ok`, then timeout |
| `pylint` | `10.00/10` |

The slow compatibility run passed 11 R2/R4 XML and full restore tests before the pre-existing 2 GiB disk-fill test (`test_300_r4_no_space`) hit the 280 s timeout. That test does not touch the changed code.

Logs: [tests-head.log](tests-head.log), [tests-base.log](tests-base.log), [backup-suite.log](backup-suite.log), [slow-tests.log](slow-tests.log), [pylint.log](pylint.log).

<details><summary>Unit test decisive lines (build host)</summary>

```text
test_040_invalid_backup_path_v4 (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_040_invalid_backup_path_v4) ... FAIL
  test_045_tar2_compressed (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_045_tar2_compressed) (name='vm1/notes.txt.000') ... FAIL
Ran 19 tests in 60.146s
FAILED (failures=9, errors=1)
test_040_invalid_backup_path_v4 (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_040_invalid_backup_path_v4) ... ok
test_042_valid_backup_path (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_042_valid_backup_path) ... ok
test_044_tar2_member_separator (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_044_tar2_member_separator) ... ok
test_046_handle_dir_refuses_symlink (qubesadmin.tests.backup.restore.TC_00_BackupRestore.test_046_handle_dir_refuses_symlink) ... Failed to open vm1/notes.txt: [Errno 40] Too many levels of symbolic links: 'notes.txt'
Ran 19 tests in 0.109s
OK
```

</details>

## Code review

An independent cross-family review of tree `9e70fcf994224ad8839f7a9436d7707e662a20f4` verified that applying both patches onto the base commit reproduces the same trees. It checked the compressed tar argument order and tested 37 invalid and 18 valid backup paths. It also exercised symlinks, directories, and FIFOs in the directory handler. Verdict: `SHIP`. See [code-review-r2.md](code-review-r2.md).

## Patches

- [0001-fix.patch](0001-fix.patch)
- [0002-tests.patch](0002-tests.patch)

## Files

| File | Contents |
|---|---|
| [live-qubes-4.3.2.log](live-qubes-4.3.2.log) | Live dom0 run, before and after |
| [live-2vm-totals.log](live-2vm-totals.log) | Two-VM `--totals` trace |
| [tests-head.log](tests-head.log) | `restore` tests on HEAD |
| [tests-base.log](tests-base.log) | `restore` tests on base |
| [backup-suite.log](backup-suite.log) | Full backup test suite |
| [slow-tests.log](slow-tests.log) | Slow compatibility tests |
| [pylint.log](pylint.log) | `pylint` output |
| [code-review-r2.md](code-review-r2.md) | Independent code review |
| [Fix commit patch](0001-fix.patch) | Fix commit |
| [Test commit patch](0002-tests.patch) | Test commit |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Code and tests | Claude Sonnet 5.6 |
| Independent code review | Gemini 4 Carbon |
| PR, issue, and proof text | Claude Sonnet 5.6 |
| Independent prose review | Gemini 4 Neon |

</details>

Written with AI assistance: code, tests, and text written by Claude Sonnet 5.6, code reviewed by Gemini 4 Carbon, text reviewed by Gemini 4 Neon, without manual checks by hand.
