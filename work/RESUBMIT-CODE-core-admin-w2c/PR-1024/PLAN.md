# Plan: QubesOS/qubes-core-admin#1024 (backup to a qube hangs on errors), revision

## Problem

A backup to a qube hangs forever when reading the source data fails or the backup is cancelled
(QubesOS/qubes-issues#9739, reported by rustybird, assigned to our account; the same hang is in
#7411, #7567 and the cancel report #6537). The open PR fixes that and a second hang in one commit:
+14/-4 in `qubes/backup.py` and +191 test lines with a new test class.

## What the code does (`Backup.backup_do`, main d6f47cb4)

The `except` block runs `put(QUEUE_ERROR)`, `await vmproc_task`, `await send_task`, `raise`.
The `finally` block closes the target's stdin and then awaits `vmproc_task`.
`qubes.Backup` in the target exits on EOF, so the await in the `except` block never returns while
the target is healthy. Marek added that await in 5e6ba4ff (2017) so that a target error is reported
instead of `CancelledError`.

## Options

A. Delete `if vmproc_task: await vmproc_task` from the `except` block and adjust the comment above
   it. The `finally` block already awaits `vmproc_task` after closing stdin, so a target error still
   replaces `CancelledError`. One test in the existing `TC_20_BackupTarget` fixture: the target
   qube is a `cat` subprocess, the source raises, and `backup_do()` must end with the source error
   within 10 s. Non-test: 2 code lines removed, comment reworded. Tests: about 20 lines.
B. Keep the PR as it is: A, plus "stop waiting for queue space when `send_task` is done"
   (`asyncio.wait` on the put and on `send_task`), and 191 test lines in a new class
   `TC_30_BackupTargetVM` with its own `setUp`.
C. A as commit 1 and the queue fix as commit 2 of the same PR.

## Trade-offs

- A fixes the issue's reproducer, the cancel case and the three linked reports. It removes code and
  adds no branch. It leaves the second hang (the target or a local write fails while the 10-slot
  queue is full and `send_task` is gone) as it is on main today.
- B and C also fix the second hang. That hang is real on main, but it was reproduced only in unit
  tests with scripted targets; the live out-of-space runs did not hang on the stock package. B puts
  two problems in one commit, and its tests are 19 lines per non-test line.
- The second hang exists with or without A, so leaving it out makes nothing worse.

## Maintainers' preference (evidence)

- One problem per change and the smallest diff: repository guide section 5 (median commit: 5
  non-test lines) and section 8; marmarek on #999 asked for less code doing the same job
  (https://github.com/QubesOS/qubes-core-admin/pull/999).
- "write such test first, to see the failure and only then fix it" (marmarek,
  https://github.com/QubesOS/qubes-core-admin/pull/859): one test that fails without the fix.
- Tests in the existing fixtures: "Mock `qdb` just as you did on `test_005_qdb_ready_later`"
  (https://github.com/QubesOS/qubes-core-admin/pull/907).
- The early wait is Marek's own line (5e6ba4ff, "prefer reporting that one"). Option A keeps that
  behaviour and the commit message says so.

## Choice

A. The second hang becomes a tracker note with the existing hunk and tests, not part of this PR
(non-security submissions are stopped since 14 Dec).

## Must keep working (checked live before and after)

- Target qube out of space: `Writing backup to VM ... failed: ...` is still the reported error.
- dom0 target write error (`/dev/full`): same error as before.
- Normal backup to a qube and to dom0, then `qvm-backup-restore --verify-only`.
- Cancel of a backup to a qube ends.

## Outcome of round 1 and choice (14 Dec, 15:50 UTC)

Three valid critiques (Gemini 4 Neon, Opus 5.5, Gemini 4 Carbon; GPT 6.3 timed out), ten blocking
points, all answered in round-1/RESPONSES.md.

Choice: C in the small form Opus proposed, because the second hang was reproduced live on the stock
package (2.2 GB qube, slow 500 MB target, 10 to 12 chunks waiting, `dd` fails with ENOSPC,
`qvm-backup` keeps running). Three commits: a `tests:` commit with the helper and a test that
passes on main; the fix for the reported hang with two failing tests; the two-line guard for the
full-queue hang with one failing test. 79 insertions and 6 deletions in all, against 201 and 4.
## Outcome of round 2 (14 Dec, 19:57 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), six blocking points, all answered in
round-2/RESPONSES.md. Two commits now: the `tests:` commit is folded into the fix of the reported
hang, and the full-queue guard keeps its own commit. The flaky target-error test and the unbounded
wait in the cancel test are fixed. Both packages were run on the lab: the first commit alone still
hangs when the target runs out of space with chunks waiting, and the second ends it. One order
stays as on main and is a tracker note, not part of the PR: a source error or a cancel first, then
a write failure before the sender takes another chunk. Tree 427ffeba; 86 insertions and 5
deletions, against 201 and 4 on the PR head.
## Outcome of round 3 (14 Dec, 22:00 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), two blocking points, both GPT's, all
answered in round-3/RESPONSES.md. The test helper now fails a test whose backup doesn't end instead
of letting its own timeout pass for an end. The second commit changed form: the put of the error
marker runs in a task that `_cancel_on_error()` cancels when the sender fails, in place of the
two-line check. Two critics had preferred the check because the order it leaves had not been seen
on a built package. It was then run: with a local target the stock package hangs in that order, and
the two commits end it with the write error. With a target qube that order ends by itself. Tree
250e367e; 96 insertions and 7 deletions, against 201 and 4 on the PR head. The order is no longer a
tracker item; the tracker note has three other things seen on the way.
