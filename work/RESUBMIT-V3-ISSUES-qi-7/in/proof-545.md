62208869ab45a66dab3aa808c10ffb7f7e4495b7
# QubesOS/qubes-core-admin-client#545: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/545 ("backup/restore: bound scrypt and xml, track tar
errors"), head `c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c`, base `main`. Tested 2026-12-12 12:17-12:20 UTC.

Evidence tier: live, bare metal, with a release4.3 port of the PR (see Build): `main` needs qubes-core-dom0 4.4 and
qrexec 4.4, which a 4.3.2 dom0 doesn't have. So this tests the PR's changes on 4.3.36, not the exact `main` head.
KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run (dom0)

`qvm-backup-restore --verify-only --passphrase-file pass <backup>` for each backup (60 s limit for the scrypt case),
then a full restore of the honest backup with `--rename-conflicting`.

| backup | stock 4.3.36 | with the PR |
|---|---|---|
| honest | exit 0, `Done.` | exit 0, `Done.` |
| repacked honest (control) | exit 0 | exit 0 |
| `private.img` removed | exit 0, `Done.` | exit 1, `Backup is missing expected files: vm37/private.img` |
| `firewall.xml.000` not a tar (correctly encrypted) | exit 0, `Done.` | exit 1, `Failed to extract: .../vm37/firewall.xml.000` |
| 40 MiB `qubes.xml` | exit 1, lxml traceback `Comment too big found` | exit 1, `Failed to extract: qubes.xml.000` (size limit, before parsing) |
| header scrypt N=2^14, p=2^14 | still running scrypt after 60 s, killed by the timeout | exit 1 after 0.4 s |
| full restore of the honest backup | exit 0; marker sha256 matches, firewall rule restored | same |

Observation on the scrypt row: with the PR the rejection is quick, but the message shown is the generic
`Corrupted backup header (hmac verification failed). Is the password correct?`. The PR's own message ("scrypt
parameters ... are out of range ..., use --ignore-scrypt-limits if you trust this backup") is not shown for the
backup header, because the header check loop turns every exception into that generic error (it is logged at debug
level only). For other files the specific message would show. This is a usability point, not a functional failure.

Restore: signed 4.3.36 packages reinstalled, `rpm -V python3-qubesadmin qubes-core-admin-client` clean, restored
test qubes removed.

## Not covered

The exact `main` head was not installed (dependency chain, see above). Paranoid-mode restore with these backups
was not run.

Files: `raw/run-c545.log` (this run), `raw/run-c545-badflag.log` (a first attempt that only failed on a wrong `-y`
option of the test script), `raw/craft545.py`, `traces.md`.

##### truncated
# QubesOS/qubes-core-admin-client#545: restore of a backup with a missing data chunk

Live check of commit `553dbb362dc94ef022c9aefdc61b8afabb26e695` ("backup/restore: fail when the data import process fails"), added on top of PR #545 (`c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c`).

On an uncompressed backup the inner "tar" step for a data chunk is `cat`, so it exits 0 even when the process that imports the data fails. If a backup is missing its second chunk, the restore imports the first chunk, the import fails, and the restore still prints `-> Done.` and exits 0.

## Environment

Qubes OS 4.3.2 in a nested lab (KVM, KSM on at L0): Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36-1.fc41` installed and unmodified (`rpm -V` clean before and after). The PR targets `main`, so the `main`, PR and PR + commit runs use those source trees with `PYTHONPATH` (`python3 -m qubesadmin.tools.qvm_backup_restore`) against the installed 4.3 dom0. The "rpm" row is the installed 4.3.36 tool.

## What was run (`live-truncated-restore.sh`, output in `live-truncated-restore.log`)

1. A 150 MiB random file in dom0's home and in the private volume of a throwaway qube, so each spans two 100 MiB chunks.
2. `qvm-backup --no-compress` of dom0 and of the qube.
3. Each backup is unpacked (`tar -xif`) and packed again as one tar with the same members in the same order, without `dom0-home/user.001.enc` or `vm24/private.img.001.enc`. The same repacking with nothing left out is the control.
4. `qvm-backup-restore` of each truncated backup with each tool version, then the honest backups with PR #545 + the commit.

## Results

| Backup | 4.3.36 rpm | main `9bd168a0` | PR #545 | PR #545 + this commit |
|---|---|---|---|---|
| dom0 home, second chunk missing | exit 0, `-> Done.` | exit 0, `-> Done.` | exit 0, `-> Done.` | exit 1, `Failed to extract: .../dom0-home/user.000` |
| qube private volume, second chunk missing | exit 0, `-> Done.` | exit 0, `-> Done.` | exit 1 | exit 1 |
| honest dom0 backup | | | | exit 0, file sha256 matches |
| honest qube backup | | | | exit 0, file sha256 in the restored qube matches |
| repacked honest dom0 backup (control) | exit 0, file matches | | | exit 0, file matches |
| `--verify-only`, honest dom0 and qube backups | | | | exit 0 |

What the truncated restores leave behind is the same with every version: the restored dom0 file is 97757184 of 157286400 bytes, and the restored qube's private volume is empty. The commit makes the restore report it; it doesn't change what gets written.

PR #545 alone already fails the truncated qube backup: there the extract step for the chunk itself fails (`ERROR: unable to extract files for .../vm24/private.img.000` is logged even by 4.3.36), which #545 now counts. For dom0-home the extract step (`cat`) succeeds and only the import process fails, which nothing checked.

The `raise` in `_handle_volume_data()` covers a volume import that fails after reading all its data. That case did not come up in this run; it is there so a volume import failure is handled the same way as the dom0-home one.

The run printed `qvm-shutdown: error: Failed to shut down: e2e-u8sub-vm-1` after checking the restored qube; the nested lab was slow to stop it and the qube was killed and removed by hand afterwards.

## Unit tests and pylint (`unittests-ci-image.log`, `unittests-slow-ci-image.log`)

In the `qubesos-ci` image from `Dockerfile.run_tests` (Fedora 45, Python 3.15.2, pylint 4.2.0, scrypt 1.3.3), the CI commands (`xvfb-run ./run-tests`, `pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`):

| Tree | `./run-tests` (892 tests) | with `ENABLE_SLOW_TESTS=1` | pylint |
|---|---|---|---|
| main `9bd168a0` | 1 error (`test_000_kde_args`) | 3 errors (`test_000_kde_args`, 2x `test_300_r4_no_space`) | 10.00, 5x W1508 in `backupcompatibility.py` |
| PR #545 + this commit | the same 1 error | the same 3 errors | the same |

The errors and pylint messages are identical on `main`, so they come from this container, not from the change (the W1508 messages are what #542 fixes).

## Files

| File | |
|---|---|
| `live-truncated-restore.sh`, `live-truncated-restore.log` | The live run |
| `0001-backup-restore-fail-when-the-data-import-process-fails.patch` | The commit, as pushed |
| `unittests.sh`, `unittests-slow.sh`, `unittests-*.log` | Unit tests and pylint |
##### 11383 folder
README.md
backup-postfix.log
backup-prefix.log
scrypt-param-probe.log
v2-regression-base.log
v2-regression-v2.log
d99ad3fbd31c8735d513987f80ec8c77890721b6
