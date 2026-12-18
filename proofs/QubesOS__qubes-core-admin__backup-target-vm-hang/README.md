# Backup to a qube hangs on errors (QubesOS/qubes-issues#9739): bare-metal test of an earlier fix

A backup to a qube hangs indefinitely if it fails while writing to the target. The command is `qvm-backup -d <qube>`. The hang happens on a source error such as `file pool cannot export running volumes`, and when the user cancels the backup (Ctrl-C in `qvm-backup`, Cancel in the GUI). The same failure with a dom0 target ends at once with an error. On bare-metal Qubes OS 4.3.2, the stock package hung in both cases. With the fix, the source error ended the backup after 4.71 s and the cancel after 3.19 s, each with its error. The logs are [live/before.log](live/before.log) and [live/after.log](live/after.log).

The fix became QubesOS/qubes-core-admin#1024, which is still open on 18 Dec 2026. The revised PR has five commits. Its description links [the run of the revised change](../QubesOS__qubes-core-admin__1024/README.md) and [the checks of each commit](../QubesOS__qubes-core-admin__1024-commits/README.md). This page tested an earlier form of the fix, [patches/fix-9739.patch](patches/fix-9739.patch).

## The cause and the fix

On an error, `Backup.backup_do()` waited for the target's `qubes.Backup` service to exit before closing its stdin. The service waits for EOF on stdin. A second hang hides in the same `except` block: `await to_send.put(QUEUE_ERROR)` never returns when the queue is full and the task that empties it is already gone. That happens when the target qube or a local file write fails.

The patch closes stdin first and waits for the target in the existing `finally` block. It also stops waiting for queue space once the sending task is done. The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.

- [patches/fix-9739.patch](patches/fix-9739.patch) applies to `main` at `d6f47cb4`.
- [patches/fix-9739-release4.3.patch](patches/fix-9739-release4.3.patch) applies to `release4.3` at `8c29e525`. It has the same hunk in `qubes/backup.py`. Its tests add only `TC_30_BackupTargetVM`, because the 4.3 branch has no `TC_20_BackupTarget`.

## Result

| Scenario | Stock 4.3.53 | Patched |
|---|---|---|
| S1: the reproducer of the issue, a running qube in a `file` pool, backup to a qube | hangs at `Making a backup... 0.01%`, killed by `timeout 60` (rc 124); `qubes.Backup` still running in the target | `Backup error: file pool cannot export running volumes`, rc 1 after 4.71 s |
| S3: Ctrl-C 3 s into a backup to a qube | client killed by `timeout 45` (rc 124); the backup stayed pending in `qubesd` about 2 min, until the target qube was killed | `Backup error: Backup cancelled`, rc 1 after 3.19 s; no `qubes.Backup` left in the target |
| S2: the target qube runs out of space (2 MiB tmpfs) | `Writing backup to VM e2e-9739-dest failed: dd: ... No space left on device`, rc 1, 7.95 s | same error, rc 1, 7.17 s |
| S4: dom0 target `/dev/full` | `Failed to write the backup, out of disk space?`, rc 1, 3.07 s | same error, rc 1, 2.60 s |
| S5a: normal backup to a qube, then `--verify-only` | rc 0, rc 0 | rc 0, rc 0 |
| S5b: normal backup to dom0, then `--verify-only` | rc 0, rc 0 | rc 0, rc 0 |

S2 and S4 are regression checks. Neither hung on stock in this small live run because the error came before the send queue filled. Three full-queue unit tests below hang on stock and pass with the patch. `test_020` and `test_021` use a target qube. `TC_20_BackupTarget.test_030` uses dom0.

The commands use full qube names ending in -dest for the target, -hang for the running qube in a file pool and -ok for an ordinary qube.

- S1: `qvm-backup -d e2e-9739-dest /home/user/bk e2e-9739-hang`
- S3: `qvm-backup -Z bzip2 -d e2e-9739-dest ...`, then `kill -INT`
- S2: `qvm-backup --no-compress -d e2e-9739-dest /tmp/tinybk e2e-9739-ok`
- S4: `qvm-backup --no-compress /dev/full e2e-9739-ok`
- S5a: `qvm-backup -d e2e-9739-dest ...`, then `qvm-backup-restore --verify-only -d e2e-9739-dest ...`
- S5b: `qvm-backup <dom0 dir> e2e-9739-ok`, then `qvm-backup-restore --verify-only ...`

## What was tested

The machine ran Qubes OS 4.3.2 on bare metal. Every log records the same boot, `boot_id 2b9452b8-...`. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0), so it didn't affect the timing above. The client was `qubes-core-admin-client-4.3.36-1.fc41`, and the test qubes were throwaway `debian-13-xfce` qubes.

| Run | `qubes-core-dom0` |
|---|---|
| Before | `4.3.53-1.fc41.noarch`, the signed package from yum.qubes-os.org |
| After | `4.3.53-1.fix9739.fc41.noarch`: the `v4.3.53` tag plus this patch, built with the spec of the repository ([build-rpm.sh](unit/build-rpm.sh)), sha256 `c2db1312...28ab0` |

The swap took the package lock of the host and restarted `qubesd`. It checked that the installed `qubes/backup.py` is the patched one, ran the scenarios, put the stock package back and ran `rpm -V` again. That showed only the mode drift of `/var/run/qubes`, which was there before the swap.

- [live/00-setup.log](live/00-setup.log): the versions, the test qubes, the `file` pool and the state of KSM memory deduplication, made by [setup.sh](live/setup.sh).
- [live/before.log](live/before.log): S1 to S5 on the stock package, plus the S3 follow-up ([scen.sh](live/scen.sh)).
- [live/swap.log](live/swap.log): the package swap, the "after" run, the revert and `rpm -V` ([swap.sh](live/swap.sh)).
- [live/after.log](live/after.log): S1 to S5 on the patched package.
- [live/99-cleanup.log](live/99-cleanup.log): the test qubes and the pool removed, the stock package confirmed.

## Unit tests and lint

The tests ran in a Fedora 41 container with Python 3.13.9. The new tests:

- `TC_20_BackupTarget.test_030_write_error_queue_full`, with `/dev/full` as a dom0 target.
- `TC_30_BackupTargetVM`, for a backup to a qube:
  - `test_000_success`
  - `test_010_source_error`
  - `test_011_cancel`
  - `test_020_target_error_queue_full`
  - `test_021_target_error_while_stopping`

Each test that checks a hang fails on the stock `qubes/backup.py` with `backup_do() hangs`, after a 10 s limit, and passes with the patch. The repository's command in the table is `./run-tests qubes/tests/backup.py`, and the stock column is the stock `qubes/backup.py`.

| Run | Stock | Patched |
|---|---|---|
| `main` (`d6f47cb4`), new tests | 4 failures, 1 error ([log](unit/p3-main-prefix-new.log)) | 7/7 OK ([log](unit/p3-main-postfix-new.log)) |
| `main`, all of `qubes.tests.backup` | | 17/17 OK ([log](unit/p2-main-postfix-backup.log)) |
| `main`, with the `./run-tests` of the repository (pytest) | | 17 passed ([log](unit/p2-main-postfix-ci.log)) |
| `release4.3` (`8c29e525`), `TC_30` and `test_030` | 4 failures, 1 error ([log](unit/p2-r43-check-prefix.log)) | 7/7 OK ([log](unit/p2-r43-check-postfix.log)) |
| `v4.3.53`, the packaged version, `TC_30` and `test_030` | 4 failures, 1 error ([log](unit/p3-v4353-prefix.log)) | 6/6 OK ([log](unit/p3-v4353-postfix.log)) |
| `TC_30` repeated 20 times | | 20 pass, 0 fail ([log](unit/p2-loop20.log)) |

The 4.3 branch and the `v4.3.53` tag have no `TC_20_BackupTarget`. So `test_030` ran there from an uncommitted copy, [scratch_9739.py](unit/scratch_9739.py). The full command trace of the stock and patched runs is in [p3-verify.log](unit/p3-verify.log), made by [verify3.sh](unit/verify3.sh).

Lint on the patched `main` tree ([lint-p2-postfix.log](unit/lint-p2-postfix.log), [lint.sh](unit/lint.sh)) is clean:

- `pylint qubes` rated the code 10.00/10.
- `mypy --ignore-missing-imports --exclude tests/ qubes` found no issues in 63 source files.
- `black -l80 --check qubes` left all 134 files unchanged, with black 26.5.1 from Fedora 44. The older black 24.4.2 of Fedora 41 wants to reformat 9 other files, which this patch does not touch.

## Not covered

- The GUI backup tool, Qube Manager, was not run. S3 uses `qvm-backup` and the same `admin.backup.Cancel` call.
- A target that stays alive but stops reading its stdin, for example a stalled USB disk as in qubes-issues#6537. The backup can still wait for such a target.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
