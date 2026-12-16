A backup to a qube can hang if reading the source fails, for example with "file pool cannot export running volumes", or if the user cancels it. On an error, qubesd waits for the target's `qubes.Backup` service to exit before it closes the service's input. A healthy target exits only when its input ends.

The first fix waits for the target only after its input is closed, which is where the code already waits. A failing target is still reported with its error.

A backup also hangs when a write fails while the send queue is full, for example when the target runs out of space. Once the sender has failed, nothing makes room in the full queue, so the error marker can't be queued. The second fix queues the error marker in a task and cancels that task when the sender fails. It uses the helper the function already uses to cancel the producer.

Qubes OS 4.3 is affected. Both fix commits cherry-pick onto release4.3 without a conflict.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53 in four builds: stock, rebuilt with fix 1, rebuilt with both fixes, and stock again. The `qubes/backup.py` changes in those builds are the ones from the two fix commits. On the stock package, three cases left `qvm-backup` running until the test stopped it: a backup of a running qube in a file pool, a Ctrl-C during a backup, and a target that ran out of space while chunks waited. With both fixes all three ended by themselves, with the source error, the cancel and the target's "No space left on device" error, and a local target that ran out of space ended with "Failed to write the backup, out of disk space?". Backups to a qube and to a dom0 directory checked with `qvm-backup-restore --verify-only`, and a target that runs out of space early, gave the same result on every package. The new unit tests fail without their fix and pass with it, and CI's commands on each commit failed the same tests as on main. I didn't run Qube Manager's backup dialog. The logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b0a401bc8ad03ac0bce3a28193ab962b6b629e7e/proofs/QubesOS__qubes-core-admin__1024/README.md) and the [commit checks page](PROOF_URL).

</details>

<details><summary>Stock 4.3.53: backup of a running qube in a file pool to a qube</summary>

```text
$ qvm-backup --yes --passphrase-file /root/test/pass -d backup-target /home/user/bk filepool-qube

[sending SIGINT to qvm-backup, as Ctrl-C does]
[exit 1 after 61.3 s; hung=1]
```

</details>

<details><summary>With both fixes: the same</summary>

```text
$ qvm-backup --yes --passphrase-file /root/test/pass -d backup-target /home/user/bk filepool-qube

Backup error: file pool cannot export running volumes
[exit 1 after 11.3 s; hung=0]
```

</details>

<details><summary>Unit tests in TC_20_BackupTarget</summary>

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

</details>

Fixes QubesOS/qubes-issues#9739
