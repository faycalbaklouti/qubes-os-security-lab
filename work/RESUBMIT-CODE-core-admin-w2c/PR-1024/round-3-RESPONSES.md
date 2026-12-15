# Responses, round 3 (patch), QubesOS/qubes-core-admin#1024

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G, blocks
submission), ai-gateway/gemini/gemini-4-neon (N, ready), anthropic/claude-opus-5-5 (O, ready after
the non-blocking changes). Two blocking points, both G's: the check-then-wait gap of the queue
check, for the second time (G1), and a test that passes although the backup hangs (G2).

After the round: two commits on d6f47cb4, as before.
1. b6ddaf19 `backup: close the target's stdin before waiting for it` (the reported hang, three
   tests, `Fixes QubesOS/qubes-issues#9739`).
2. f1a5c42a `backup: report write errors when the send queue is full` (the full-queue hang, one
   test).
Tree 250e367e. `git diff --shortstat d6f47cb4`: PR head 201 insertions and 4 deletions, the tree of
round 3 86 and 5, now 96 and 7 (`qubes/backup.py` 8 and 5, tests 88 and 2). The 10 more insertions
than in round 3: 7 in `run_backup()` (G2), 2 in `qubes/backup.py` (G1: a task and the existing
helper in place of the check), 1 in the test of the second commit. The reasons are under G1 and G2.

## Blocking

G1. `if not send_task.done()` covers a sender that has ended, not one that ends while
`put(QUEUE_ERROR)` waits. Outcome: fixed in the code that owns the wait, with no new branch.

What changed. The `except` block of `backup_do()` no longer waits for the put itself:

    put_task = asyncio.ensure_future(to_send.put(QUEUE_ERROR))
    asyncio.ensure_future(self._cancel_on_error(send_task, put_task))

`await send_task` and the comment below it are as before, and the `if` is gone.
`_cancel_on_error()` is the helper this function already uses twice, a few lines above, to cancel
the element before a failed one. Marek's d4e91209 added it: "If further element of chain fail,
cancel previous one to avoid deadlock". The put of the error marker was the one wait on the sender
that the helper didn't cover. If the sender ends without an error, it has taken `QUEUE_FINISHED` or
`QUEUE_ERROR` off the queue, and every `get()` makes room for a waiting put first, so no put stays
behind.

G proposed a `finally` that cancels the put. The helper does the same cancel in the form the
function already has, without a second `try` level.

Why the check didn't stay, although N and O chose it. Their reason was that the remaining order had
not been seen on a built package. I ran it (table below, `evidence/lab-results.txt`):

- With a local target it hangs on the stock package (L2): Ctrl-C while twelve chunks are in dom0,
  then the target runs out of space in the chunk being written. `qvm-backup` was still running
  60 s after the target was full, and a second Ctrl-C ended it with "Backup cancelled", so the
  write error was never shown. The check form does the same put as the stock code there, because
  the sender is alive when the `except` block runs (unit arm G below). With the two commits the run
  ends by itself with "Failed to write the backup, out of disk space?".
- With a target qube the same order ends by itself, also with the first commit alone (S4). The
  reason is in `SendWorker.run()`: when the target's service is gone, `tar` dies of SIGPIPE, asyncio
  reports -13, `retcode >= 2` is false, and the sender goes on to the next chunk, which makes room
  for the put. A full local target makes `tar` exit with 2, and the sender raises
  (`evidence/sigpipe_probe.out`). So the order G reproduced with `/dev/full` is the local-target
  one.

The rest of the comparison:
- Size: the second commit changes 4 code lines and 1 comment line in `qubes/backup.py`, against 2
  and 1 with the check. The branch has 13 changed non-test lines.
- One mechanism for one idea (C3.7, C1.2): "nobody waits on the queue of a failed sender" is what
  `_cancel_on_error(send_task, ...)` already does for the producer. A `done()` check beside it would
  be a second mechanism for the same idea, and it covers less.
- No new branch (C3.8 a): one `await` became a task plus the helper call.

The test of the second commit now uses the order the check doesn't cover: the source fails when
the queue is full and the sender is writing to `/dev/full`. It fails at the 10-second limit with
the base's `backup.py`, with the first commit's and with the check form, and it passes on the head.
I kept one test, not two, which G also asked for: both orders run the same two statements, the
commit message names one behaviour, and the other order is covered live (S3, and L1 for a local
target). The two commits have 57 test code lines; the checker warns above 60.

`TRACKER-NOTE.md` no longer has this order as an item, and FACTS.md won't carry it as a limit.

G2. `test_030_target_vm_error` passed although the backup only ended because the test's own timeout
cancelled it. Outcome: fixed in the test helper. `run_backup()` now waits with
`asyncio.wait([task], timeout=10)`. If the task isn't done, it cancels and collects it and fails
with "backup_do() did not end" before the result is looked at. Arm D shows it: with the link
removed that cancels the sender when the target fails, `test_030` fails after 10 s with that
message (`logs/1024-final-arms.txt`). The sentence in the first commit's message ("so a hang fails
the test") now holds for every test that uses the helper.

## Non-blocking

G3, N1, O1. The comment in the `except` block was half wrong after the first commit: fixed as O
proposed. Marek's sentence is edited in place: "in such a case this await, or the one on
vmproc_task in the finally block (after closing the target's stdin), will raise exception,
covering CancelledError - this is intended behaviour". The two lines I had added below it are gone.

G4. The stand-in target that reads its line first, the `started` event and the one bounded helper:
kept, as G says.

G5. "Keep `queue.maxsize + 2` for the sender-first case. Add the other ordering": changed to one
test with the other ordering (`queue.maxsize + 1` chunks, then the source fails). Reasons under G1.

G6. Live checks on the revised packages: done again on packages built from this tree (table). The
early-cancel problem on 4.3 stays in the tracker note.

G7, O-choice, N-choice. Two commits, each with its tests: kept.

G8, O2. First commit's message. "A target error still replaces the other exception there." was
vague: now "If the target fails, backup_do() still reports its error." The cause sentence starts
"On an error, backup_do() waits ...", as O asked. The sentence about `run_backup()` is its own
paragraph, as N asked, and it holds now (G2).

G9, N3, O3, O4. Second commit's message: written again for the new form, with one term for the
queue ("the send queue") and no elliptical "Skip QUEUE_ERROR":

    A backup hangs when a write fails while the send queue is full. For
    example, a slow target qube runs out of space. Once the sender has
    failed, nothing makes room in the queue for QUEUE_ERROR, and
    backup_do() waits for that room forever.

    Queue QUEUE_ERROR in a task. _cancel_on_error() cancels that task when
    the sender fails, and backup_do() reports the write error.

O5. "The subject of the second commit is wider than what it fixes": no longer. The commit covers
both orders, so the subject holds without a limit.

G10, O6. Checker results on this tree. `--kind commit-msg`: 0 FAIL and 1 WARN on each message, the
`backup:` prefix, which the file's own history uses (Marek's 5e6ba4ff, ec10371a and 8a04abe4).
`--kind shape`: 0 FAIL, 1 WARN (`old-tests`): the two removed lines are the class docstring, which
now also covers a target qube, and the unbounded `run_until_complete(self.backup.backup_do())` in
`run_backup()`. Signing is the judge's step (push.md).

## The choice between the two forms of the second commit

G chose the cancellation-safe form. N and O chose the two-line check, because the remaining order
was on main and had not been seen on a built package. Where critics disagree, the evidence of the
maintainers' preference decides: the function's own way of not waiting on a failed element is
`_cancel_on_error()` (d4e91209, used again in 5e6ba4ff), the order was then seen on the stock
package (L2), and the cost is two lines. So the helper form is on the branch. The shape round sees
this code for the first time; a reviewer who finds it larger than the bug needs should say which
lines to remove.

## Unit arms on the two commits (`logs/1024-final-arms.txt`)

- A, base `backup.py` with the head's tests: `test_031`, `test_032` and `test_040` fail.
- B, first commit's `backup.py` with the head's tests: only `test_040` fails.
- G, the check form of round 3 with the head's tests: only `test_040` fails.
- C, first commit as committed: 14 passed. Head: 15 passed. 200 runs of the class in a row pass.
- D, head without the link that cancels the sender when the target fails: `test_030` fails with
  "backup_do() did not end".
- Lint on the head: black 26.12.0 passes; pylint 4.2.0 exits 2 with five `import-error` lines for
  `sphinx` in `qubes/dochelpers.py`, on the base and on the branch; mypy 1.16.0, run without
  `--install-types --non-interactive` (no network in the container), reports no issues in 63 source
  files (`logs/ci2-new-1024.log`).

## Lab runs of the packages built from this tree

Qubes OS 4.3.2 lab, 14 Dec, 20:30 to 22:00 UTC. Packages: v4.3.53 plus the `qubes/backup.py` hunk
of the first commit (sha256 29a4ede1) and of both commits (ce266056); the installed file has the
sha256 of each build. Stock was restored after each session (`rpm -V` as before the swap).

| Scenario | stock 4.3.53 | first commit | both commits |
|---|---|---|---|
| S1 source error, backup to a qube | no result after 60 s | the source error after 9 s | after 11 s |
| S2 Ctrl-C during a backup to a qube | still running 30 s later | ends after 8 s | after 3 s |
| S3 target qube out of space, chunks waiting | still running 60 s after the target ended | the same | the target's error, no wait |
| S4 Ctrl-C with a full queue, then the target qube runs out of space | not run (S2 already hangs) | the target's error, 1 s after the target ended | the same |
| L1 local target out of space, chunks waiting | still running 60 s after the target was full | not run | the write error, no wait |
| L2 Ctrl-C with a full queue, then the local target runs out of space | still running 60 s after the target was full | not run | the write error 36 s after the Ctrl-C, no wait |
| K1 to K4 (target out of space with no chunk waiting, /dev/full in dom0, normal backup to a qube and to dom0 with verify) | pass | pass | pass |

In L1 and L2 the target is a file system mounted sync in dom0. Once twelve chunks are in dom0, the
script takes all but 3 MiB of the free space with a second file, so the backup runs out of space in
the chunk it is writing (`e2e/local.sh`).
