# Tracker notes from the rework of QubesOS/qubes-core-admin#1024

Three things seen while reworking the PR. None is part of it. All are non-security and stay in the
tracker.

## 1. On 4.3, a cancel in the first seconds of a backup to a qube leaves the target service running

What breaks: on `qubes-core-dom0-4.3.53`, Ctrl-C right after `qvm-backup -d QUBE` starts prints
`Backup error: Backup cancelled` at once, but `qubes.Backup` (`dd`) keeps running in the target
qube until the qube is killed, and a second `admin.backup.Cancel` answers that no backup is running.

Cause (source reading): on 4.3, `backup_do()` starts the target service before
`await self._prepare_backup_header()`, and both are before the `try` whose `finally` block closes
the service's stdin. A cancel that arrives while the header is prepared skips that block. On main
the header is prepared first, so the window is only the `run_service()` call itself.

How to see it: live, stock 4.3.53 on Qubes OS 4.3.2 (nested lab), SIGINT to `qvm-backup` as soon as
the target service is connected: log `s2probe-stock-d0.log` in the lane's lab logs. With SIGINT
3 s and 6 s after that point the reported hang shows instead.

Evidence tier: live on stock 4.3.53, one run; main not run.

Patch: none written. Not covered by the PR, which changes the `except` block inside that `try`.

## 2. The sender takes a `tar` that a signal killed for a success

What happens: when the target qube's `qubes.Backup` service ends during a backup (the target is out
of space, or the qube shuts down), the `tar -cO` that writes the current chunk dies of SIGPIPE.
`SendWorker.run()` treats only `retcode >= 2` as an error, and asyncio reports -13. So the sender
removes the chunk file and starts the next chunk into the closed pipe, and goes on like that until
`_cancel_on_error()` cancels it.

Effect seen: none for the user. The backup still ends with the target's error, because
`backup_do()` waits for the target's service at the end. Chunks that nobody received are deleted,
which doesn't matter for a backup that has failed.

How to see it: `tools/sigpipe_probe.py` of the lane runs the sender's `tar` command line against a
pipe without a reader (return code -13) and against `/dev/full` (return code 2); output in
`PR-1024/evidence/sigpipe_probe.out`. It also explains one lab result: with only the first commit of
the PR, a cancelled backup whose target qube then runs out of space ends by itself (scenario S4),
because the sender goes on and makes room in the queue.

Evidence tier: a probe in a container with the same command line; the live behaviour is inferred
from the S4 result, not traced inside qubesd. Main has the same `retcode >= 2` check.

Patch: none written.

## 3. A cancelled backup keeps writing

What happens, in two parts:

- After a cancel, `backup_do()` puts its error marker behind the chunks that are already in the
  queue and waits for the sender, which first writes all of them (up to ten chunks of 100 MB). With
  a slow target the backup goes on for a long time after Ctrl-C. A second Ctrl-C stops it.
- When the sender is cancelled while it writes a chunk (a second Ctrl-C, or the target's service
  failed), its `tar` child is not stopped. It keeps writing the chunk to the target.

How to see it: live on Qubes OS 4.3.2 (nested lab). First part: scenario S4 on both test packages
(the target file grew from 225 MB to the 264 MB that fit after the Ctrl-C) and scenario L2. Second
part: stock 4.3.53, backup to a slow local directory, two Ctrl-C: `tar -cO --posix -C /tmp/...
vm29/private.img.000.enc`, a child of qubesd, was still writing to the target file after
`qvm-backup` had ended with "Backup cancelled", and the file system could not be unmounted until
that process was stopped (log `aborted/2-local-stock-cancel.log` in the lane's lab logs).

Evidence tier: live on stock 4.3.53, seen while test runs were stopped, not as a planned scenario;
main not run.

Patch: none written. The PR doesn't change when the sender stops.
