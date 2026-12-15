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
