# Facts for the description of QubesOS/qubes-core-admin#1024

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026, after the shape round said `ship` for the final tree 250e367e (five commits on main d6f47cb4: tests that pass on main, fix 1, its tests, fix 2, its test). Sources: the final diff, the live run of 14 Dec (LIVE_URL below) and this lane's runs of CI's commands (PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (new; the old one, "don't hang on errors when writing to a qube", doesn't fit the first fix, where the source fails or the user cancels): `backup: don't hang when a backup fails or is cancelled [bug:mid]`

Kind: `bug` (a hang of dom0's backup tool, reported by a user; no security claim).

## What breaks and why (V)

1. A backup to a qube can hang if reading the source fails (for example "file pool cannot export running volumes") or the user cancels it (QubesOS/qubes-issues#9739).
2. Cause: on an error, qubesd waits for the target's `qubes.Backup` service to exit before it closes the service's input, and a healthy target exits only when its input ends.
3. Fix 1: wait for the target only after its input is closed, where the code already waits. A failing target is still reported with its error.
4. A backup also hangs when a write fails while the send queue is full, for example when the target runs out of space. Once the sender has failed, nothing makes room in the full queue, so the error marker can't be queued.
5. Fix 2: queue the error marker in a task and cancel that task when the sender fails, with the helper the function already uses to cancel the producer.
6. Qubes OS 4.3 is affected: both fix commits cherry-pick onto release4.3 without a conflict.

## Testing and verification (T: these five short sentences, close to this wording; no semicolons)

7. The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, stock, rebuilt with fix 1, rebuilt with both fixes, and stock again, and the `qubes/backup.py` changes in those builds are the ones of the two fix commits.
8. On the stock package a backup of a running qube in a file pool, a Ctrl-C during a backup, and a target that ran out of space while chunks waited all left `qvm-backup` running until the test stopped it.
9. With both fixes all three ended by themselves, with the source error, the cancel and the target's "No space left on device" error, and a local target that ran out of space ended with "Failed to write the backup, out of disk space?".
10. Backups to a qube and to a dom0 directory with `qvm-backup-restore --verify-only`, and a target that runs out of space early, gave the same result on every package.
11. The new unit tests fail without their fix and pass with it, CI's commands on main and on each commit gave the same failing tests as main, Qube Manager's backup dialog wasn't run, and the logs are on the [live test page](LIVE_URL) and the [commit checks page](PROOF_URL).

LIVE_URL is https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b0a401bc8ad03ac0bce3a28193ab962b6b629e7e/proofs/QubesOS__qubes-core-admin__1024/README.md (write it as this full URL). PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

12. Fold "Stock 4.3.53: backup of a running qube in a file pool to a qube":

```text
$ qvm-backup --yes --passphrase-file /root/test/pass -d backup-target /home/user/bk filepool-qube

[sending SIGINT to qvm-backup, as Ctrl-C does]
[exit 1 after 61.3 s; hung=1]
```

13. Fold "With both fixes: the same":

```text
$ qvm-backup --yes --passphrase-file /root/test/pass -d backup-target /home/user/bk filepool-qube

Backup error: file pool cannot export running volumes
[exit 1 after 11.3 s; hung=0]
```

14. Fold "Unit tests in TC_20_BackupTarget":

```text
main's code with the final tests:
3 failed, 6 passed, 6 deselected, 1 warning in 31.08s
fix 1 only, with the final tests (test_040_write_error_full_queue fails):
1 failed, 8 passed, 6 deselected, 1 warning in 10.64s
the final tree:
9 passed, 6 deselected, 1 warning in 0.63s
both fixes reverted:
3 failed, 6 passed, 6 deselected, 1 warning in 31.04s
```

## Trailer (last lines, in this order)

15. `Fixes QubesOS/qubes-issues#9739`
16. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history, the old 191-line test class, the simpler form of fix 2 that was dropped.
- Case labels (S1, L1) and lab names; that the test machine was nested; KSM (the times only tell a backup that ends from one that doesn't).
