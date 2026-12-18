# QubesOS/qubes-core-admin-client#545: restore of a backup with a missing data chunk

A restore of an uncompressed backup that misses the second chunk of dom0's home directory reported success, although the restored file was cut short. It printed `-> Done.` and exited 0. Only an extra commit on top of the pull request made that restore exit 1. The runs were on Qubes OS 4.3.2 running nested under KVM, and the log is [`live-truncated-restore.log`](live-truncated-restore.log).

On an uncompressed backup, the inner "tar" step for a data chunk is `cat`. So it exits 0 even when the process that imports the data fails. If a backup misses its second chunk, the restore imports the first chunk, the import fails, and the restore still prints `-> Done.` and exits 0.

This page is a live check of the commit `553dbb362dc94ef022c9aefdc61b8afabb26e695` ("backup/restore: fail when the data import process fails"). That commit was added on top of [QubesOS/qubes-core-admin-client#545](https://github.com/QubesOS/qubes-core-admin-client/pull/545) at `c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c`. The pull request was later narrowed to one fix, and the [record of that version](../QubesOS__qubes-core-admin-client__545-rework/README.md) tests it. That record lists a volume import that fails inside `_handle_volume_data()` as still only logged.

## What was run

The script is [`live-truncated-restore.sh`](live-truncated-restore.sh), and its output is [`live-truncated-restore.log`](live-truncated-restore.log).

1. A 150 MiB random file in dom0's home and in the private volume of a throwaway qube, so each spans two 100 MiB chunks.
2. `qvm-backup --no-compress` of dom0 and of the qube.
3. Each backup is unpacked with `tar -xif` and packed again as one tar, with the same members in the same order. The repacked file leaves out `dom0-home/user.001.enc` or `vm24/private.img.001.enc`. The same repacking with nothing left out is the control.
4. `qvm-backup-restore` of each truncated backup with each tool version, then the honest backups with PR #545 + the commit.

## Results

The "rpm" tool is the installed 4.3.36. The other three are source trees.

### dom0 home, second chunk missing

| Tool | Result |
|---|---|
| 4.3.36 rpm | exit 0, `-> Done.` |
| main `9bd168a0` | exit 0, `-> Done.` |
| PR #545 | exit 0, `-> Done.` |
| PR #545 + this commit | exit 1, `Failed to extract: .../dom0-home/user.000` |

### The qube's private volume, second chunk missing

| Tool | Result |
|---|---|
| 4.3.36 rpm | exit 0, `-> Done.` |
| main `9bd168a0` | exit 0, `-> Done.` |
| PR #545 | exit 1 |
| PR #545 + this commit | exit 1 |

### Honest backups

| Backup | Result |
|---|---|
| honest dom0 backup, PR #545 + this commit | exit 0, file sha256 matches |
| honest qube backup, PR #545 + this commit | exit 0, file sha256 in the restored qube matches |
| repacked honest dom0 backup (control), 4.3.36 rpm and PR #545 + this commit | exit 0, file matches |
| `--verify-only`, honest dom0 and qube backups, PR #545 + this commit | exit 0 |

### What the results mean

Every version leaves the same truncated restore result. The restored dom0 file is 97757184 of 157286400 bytes, and the restored qube's private volume is empty. The commit changes error reporting, not the restored contents.

PR #545 alone already fails the truncated qube backup. There the extract step for the chunk itself fails, and #545 now counts that. Even 4.3.36 logs `ERROR: unable to extract files for .../vm24/private.img.000`. For dom0-home, the extract step (`cat`) succeeds and only the import process fails, which nothing checked.

The `raise` in `_handle_volume_data()` covers a volume import that fails after reading all its data. This run didn't cover that case. The check handles a failed volume import like a failed dom0-home import.

After checking the restored qube, `qvm-shutdown` printed `error: Failed to shut down` for it. The nested system was slow to stop the qube, so it was killed and removed by hand afterwards.

## Unit tests and pylint

The tests ran in the qubesos-ci image from `Dockerfile.run_tests`, with Fedora 45, Python 3.15.2, pylint 4.2.0 and scrypt 1.3.3. They used the CI commands `xvfb-run ./run-tests` and `pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`. The logs are [`unittests-ci-image.log`](unittests-ci-image.log) and [`unittests-slow-ci-image.log`](unittests-slow-ci-image.log).

On main at `9bd168a0`:

- `./run-tests` (892 tests) gave 1 error, `test_000_kde_args`.
- With `ENABLE_SLOW_TESTS=1` it gave 3 errors. They were `test_000_kde_args` and 2x `test_300_r4_no_space`.
- pylint rated the code 10.00, with 5x W1508 in `backupcompatibility.py`.

PR #545 + this commit gave the same results: 1 error, 3 errors with slow tests, and the same pylint score and warnings. So none of them comes from the change. The W1508 messages are the ones that QubesOS/qubes-core-admin-client#542 addressed. `main` fixed them on 14 December 2026 in `38dc70db`.

## Environment

- Qubes OS 4.3.2 running nested under KVM, with Xen 4.19.6 and dom0 kernel 6.18.66-2.
- KSM was on in the KVM host. This functional test measures no timing or memory.
- dom0 had `qubes-core-dom0-4.3.53` and the installed, unmodified `qubes-core-admin-client-4.3.36-1.fc41`. `rpm -V` was clean before and after.
- The PR targets `main`. So the runs with `main`, with the PR and with the PR plus the commit used those source trees with `PYTHONPATH`, against the installed 4.3 dom0. The tool ran as `python3 -m qubesadmin.tools.qvm_backup_restore`.

## Files

- [`live-truncated-restore.sh`](live-truncated-restore.sh) and [`live-truncated-restore.log`](live-truncated-restore.log): the live run.
- [`0001-backup-restore-fail-when-the-data-import-process-fails.patch`](0001-backup-restore-fail-when-the-data-import-process-fails.patch): the commit, as pushed.
- [`unittests.sh`](unittests.sh) and [`unittests-slow.sh`](unittests-slow.sh): the unit tests and pylint.
- The two `unittests-*.log` files: their output.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
