# Backup to a qube hangs on errors (QubesOS/qubes-issues#9739)

`qvm-backup -d <qube>` hangs forever when the backup fails while writing to a
qube: a source error such as `file pool cannot export running volumes`, or a
cancel (Ctrl-C in `qvm-backup`, Cancel in the GUI). The same failure with a dom0
target ends at once with an error. The fix is a small change (10 lines added,
4 removed, half of them comments) in the error path of `Backup.backup_do()` in
`qubes/backup.py` (`qubes-core-admin`).

Why it hangs: on an error, `backup_do()` waited for the target's
`qubes.Backup` service to exit before it closed the service's stdin, and the
service waits for EOF on stdin. A second hang hides in the same `except` block:
`await to_send.put(QUEUE_ERROR)` never returns when the queue is full and the
task that empties it is already gone (the target qube failed, or writing to a
local file failed).

The patch closes stdin first and waits for the target in the existing
`finally` block, and stops waiting for queue space once the sending task is
done.

## Patches

| File | Applies to |
|---|---|
| [patches/fix-9739.patch](patches/fix-9739.patch) | `main` at `d6f47cb4` |
| [patches/fix-9739-release4.3.patch](patches/fix-9739-release4.3.patch) | `release4.3` at `8c29e525` (same `qubes/backup.py` hunk; tests only add `TC_30_BackupTargetVM`, because `TC_20_BackupTarget` is not on `release4.3`) |

## Live test on bare-metal Qubes OS 4.3.2

Environment: real hardware, dom0 with KSM off (`/sys/kernel/mm/ksm/run` = 0),
one boot for the whole run (`boot_id 2b9452b8-...`, recorded in every log),
`qubes-core-admin-client-4.3.36-1.fc41`, throwaway `debian-13-xfce` qubes.

| Phase | `qubes-core-dom0` |
|---|---|
| Before | `4.3.53-1.fc41.noarch` (signed package from yum.qubes-os.org) |
| After | `4.3.53-1.fix9739.fc41.noarch`: the `v4.3.53` tag plus this patch, built with the repo's own spec (`unit/build-rpm.sh`), sha256 `c2db1312...28ab0` |

The swap took the host's package lock, restarted `qubesd`, checked that the
installed `qubes/backup.py` is the patched one, ran the scenarios, reinstalled
the stock package and checked `rpm -V` again (only the `/var/run/qubes` mode
drift that was there before the swap).

| Scenario | Command | Stock 4.3.53 | Patched |
|---|---|---|---|
| S1: issue #9739 reproducer, running qube in a `file` pool, target qube | `qvm-backup -d e2e-9739-dest /home/user/bk e2e-9739-hang` | hangs at `Making a backup... 0.01%`, killed by `timeout 60` (rc 124); `qubes.Backup` still running in the target | `Backup error: file pool cannot export running volumes`, rc 1 after 4.71 s |
| S3: Ctrl-C 3 s into a backup to a qube | `qvm-backup -Z bzip2 -d e2e-9739-dest ...`, then `kill -INT` | client killed by `timeout 45` (rc 124); the backup stayed pending in `qubesd` about 2 min, until the target qube was killed | `Backup error: Backup cancelled`, rc 1 after 3.19 s; no `qubes.Backup` left in the target |
| S2: target qube out of space (2 MiB tmpfs) | `qvm-backup --no-compress -d e2e-9739-dest /tmp/tinybk e2e-9739-ok` | `Writing backup to VM e2e-9739-dest failed: dd: ... No space left on device`, rc 1, 7.95 s | same error, rc 1, 7.17 s |
| S4: dom0 target `/dev/full` | `qvm-backup --no-compress /dev/full e2e-9739-ok` | `Failed to write the backup, out of disk space?`, rc 1, 3.07 s | same error, rc 1, 2.60 s |
| S5a: normal backup to a qube, then `--verify-only` | `qvm-backup -d e2e-9739-dest ...`; `qvm-backup-restore --verify-only -d e2e-9739-dest ...` | rc 0, rc 0 | rc 0, rc 0 |
| S5b: normal backup to dom0, then `--verify-only` | `qvm-backup <dom0 dir> e2e-9739-ok`; `qvm-backup-restore --verify-only ...` | rc 0, rc 0 | rc 0, rc 0 |

S2 and S4 did not hang on the stock package in this small live run: the error
came before the send queue was full. They are here as no-regression checks.
The full-queue hang is shown by the unit tests `test_020`, `test_021` and
`TC_20_BackupTarget.test_030` below, which hang on the stock code and pass with
the patch.

Logs:

- [live/00-setup.log](live/00-setup.log): versions, KSM state, test qubes and the `file` pool ([live/setup.sh](live/setup.sh))
- [live/before.log](live/before.log): S1 to S5 on the stock package, plus the S3 follow-up ([live/scen.sh](live/scen.sh))
- [live/swap.log](live/swap.log): package swap, the "after" run, revert and `rpm -V` ([live/swap.sh](live/swap.sh))
- [live/after.log](live/after.log): S1 to S5 on the patched package
- [live/99-cleanup.log](live/99-cleanup.log): test qubes and pool removed, stock package confirmed

## Unit tests and lint (Fedora 41 container, Python 3.13.9)

New tests: `TC_20_BackupTarget.test_030_write_error_queue_full` (dom0 target,
`/dev/full`) and `TC_30_BackupTargetVM` (`test_000_success`,
`test_010_source_error`, `test_011_cancel`, `test_020_target_error_queue_full`,
`test_021_target_error_while_stopping`). Each test that checks a hang fails on
the stock `qubes/backup.py` with `backup_do() hangs` (10 s limit) and passes
with the patch.

| Run | Stock `qubes/backup.py` | Patched |
|---|---|---|
| `main` (`d6f47cb4`), new tests | 4 failures, 1 error ([unit/p3-main-prefix-new.log](unit/p3-main-prefix-new.log)) | 7/7 OK ([unit/p3-main-postfix-new.log](unit/p3-main-postfix-new.log)) |
| `main`, whole `qubes.tests.backup` | | 17/17 OK ([unit/p2-main-postfix-backup.log](unit/p2-main-postfix-backup.log)) |
| `main`, repo's `./run-tests qubes/tests/backup.py` (pytest) | | 17 passed ([unit/p2-main-postfix-ci.log](unit/p2-main-postfix-ci.log)) |
| `release4.3` (`8c29e525`), `TC_30` + `test_030` | 4 failures, 1 error ([unit/p2-r43-check-prefix.log](unit/p2-r43-check-prefix.log)) | 7/7 OK ([unit/p2-r43-check-postfix.log](unit/p2-r43-check-postfix.log)) |
| `v4.3.53` (the packaged version), `TC_30` + `test_030` | 4 failures, 1 error ([unit/p3-v4353-prefix.log](unit/p3-v4353-prefix.log)) | 6/6 OK ([unit/p3-v4353-postfix.log](unit/p3-v4353-postfix.log)) |
| `TC_30` repeated 20 times | | 20 pass, 0 fail ([unit/p2-loop20.log](unit/p2-loop20.log)) |

On `release4.3` and `v4.3.53`, `TC_20_BackupTarget` does not exist, so
`test_030` ran from an uncommitted copy ([unit/scratch_9739.py](unit/scratch_9739.py)).
The full command trace of the stock/patched runs is in
[unit/p3-verify.log](unit/p3-verify.log) ([unit/verify3.sh](unit/verify3.sh)).

Lint on the patched `main` tree ([unit/lint-p2-postfix.log](unit/lint-p2-postfix.log), [unit/lint.sh](unit/lint.sh)):
`pylint qubes` rated 10.00/10, `mypy --ignore-missing-imports --exclude tests/ qubes`
found no issues in 63 source files, `black -l80 --check qubes` (black 26.5.1,
Fedora 44) left all 134 files unchanged. The older black 24.4.2 in Fedora 41
wants to reformat 9 other files that this patch does not touch.

## Not tested

The GUI backup tool (Qube Manager) was not run; S3 uses `qvm-backup` and the
same `admin.backup.Cancel` call. A target that stays alive but stops reading
its stdin (for example a stalled USB disk, as in qubes-issues#6537) was not
tested, and the patch doesn't try to handle it: the backup can still wait for
such a target.
