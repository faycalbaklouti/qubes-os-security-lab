# qubes-core-admin-client#545: restore verification accepts damaged backups (first version of the PR)

Backup verification accepted two damaged backups on Qubes OS 4.3.2: one that lost the private volume of a qube, and one whose firewall archive is not a tar file. With `qvm-backup-restore --verify-only`, both ended with `Done.` and exit 0. On a backup header with heavy scrypt parameters, stock 4.3.36 ran until the test's 60-second timeout. The first version of the pull request refused all three with exit 1, and an honest backup still verified and restored. The run was on bare metal on 12 December 2026, and its log is [`raw/run-c545.log`](raw/run-c545.log).

The pull request is [QubesOS/qubes-core-admin-client#545](https://github.com/QubesOS/qubes-core-admin-client/pull/545), then titled "backup/restore: bound scrypt and xml, track tar errors". This record tested its first commit, `c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c`, from 12:17 to 12:20 UTC. A later commit, `553dbb36`, has [its own record](../QubesOS__qubes-core-admin-client__545-truncated-chunks/README.md). On 16 December 2026 the pull request was narrowed to one fix for [QubesOS/qubes-issues#11402](https://github.com/QubesOS/qubes-issues/issues/11402): the restore exits with an error when an archive fails to extract. The scrypt and `qubes.xml` limits tested here are no longer part of it, and the [record of the current version](../QubesOS__qubes-core-admin-client__545-rework/README.md) tests it.

## Result

Each backup went through `qvm-backup-restore --verify-only --passphrase-file pass <backup>` in dom0, with a 60 s limit for the scrypt case. The honest backup was then restored in full with `--rename-conflicting`.

| Backup | Stock 4.3.36 | PR |
|---|---|---|
| honest | exit 0 | exit 0 |
| repacked honest (control) | exit 0 | exit 0 |
| `private.img` removed | exit 0 | exit 1 |
| firewall archive not a tar (correctly encrypted) | exit 0 | exit 1 |
| 40 MiB `qubes.xml` | exit 1, lxml traceback | exit 1, size limit, before parsing |
| header scrypt N=2^14, p=2^14 | exit 124, killed by the 60 s timeout | exit 1 after 0.4 s |
| full restore of the honest backup | exit 0 | exit 0 |

Every verify run with exit 0 printed `Done.` The firewall archive is `firewall.xml.000` of the test qube. On stock the 40 MiB `qubes.xml` fails in lxml with `Comment too big found`. With the PR, the four refusals read as follows (lines 98, 102, 107 and 111 of the log):

```text
      qvm-backup-restore: error: Backup is missing expected files: vm37/private.img
      qubesadmin.exc.QubesException: Failed to extract: /root/QubesIncoming/backup#restore/tmpdelglv41/vm37/firewall.xml.000
      qubesadmin.exc.QubesException: Failed to extract: qubes.xml.000
      qvm-backup-restore: error: Corrupted backup header (hmac verification failed). Is the password correct?
```

In both full restores the marker file kept the sha256 of the original. The qube restored with the PR also lists the original firewall rule, `192.0.2.1/32`. The last fold of [traces.md](traces.md) shows both checks.

### The message in the scrypt case

With the PR the scrypt backup is rejected quickly, but the message is the generic `Corrupted backup header (hmac verification failed). Is the password correct?`. The PR's own message, `scrypt parameters ... are out of range ..., use --ignore-scrypt-limits if you trust this backup`, doesn't appear for the backup header. The header check loop turns every exception into the generic error and logs the reason at debug level only. For other files the specific message would show. This is a usability point, not a functional failure.

## How it was tested

The test used a release4.3 port of the PR. `main` needs qubes-core-dom0 4.4 and qrexec 4.4, which a 4.3.2 dom0 doesn't have. So the PR was backported to v4.3.36 and built as RPMs, as the [build notes](traces/01-build-how-the-tested-packages-were-made.txt) describe.

The honest backup holds one test qube with a 5 MiB random marker file and one firewall rule. [`raw/craft545.py`](raw/craft545.py) made the damaged copies from it.

After the full restores, the script's own start, firewall and removal steps got an empty qube name and printed usage errors (lines 51 to 66 and 116 to 131 of the log). The marker and firewall check of the last fold was run on the two restored qubes instead. The original record says the restored test qubes were removed afterwards. No published log shows that step.

At the end the signed 4.3.36 packages were reinstalled, and the log records `rpm -V python3-qubesadmin qubes-core-admin-client: clean`. KSM was off in dom0 (`run=0` in the log), so it had no part in the timing of the scrypt row.

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2 test machine, 32 GiB |
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| `qubes-core-dom0` | 4.3.53-1.fc41, stock |
| `python3-qubesadmin`, `qubes-core-admin-client` | 4.3.36 |
| `qubes-core-qrexec-dom0` | 4.3.15 |
| Test qubes | based on fedora-44-xfce |

## Not covered

- The exact `main` head was not installed.
- A paranoid-mode restore of these backups was not run.

## Files

| File | What it holds |
|---|---|
| [raw/run-c545.log](raw/run-c545.log) | this run |
| [raw/run-c545-badflag.log](raw/run-c545-badflag.log) | a first attempt that only failed on a wrong `-y` option of the test script |
| [raw/craft545.py](raw/craft545.py) | the script that makes the damaged backups from the honest one |
| [traces.md](traces.md), [traces/](traces/) | the run as folds, and the same steps as separate text files |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
