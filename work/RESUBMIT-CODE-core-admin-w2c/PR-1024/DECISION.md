# QubesOS/qubes-core-admin#1024: decision

Decision: **rewrite.** Two small commits replace the one on the PR: the reported hang, and the hang
with a full queue. The tests move into the existing test class. One force-push.

Read on 14 Dec 2026 (13:52 and 20:02 UTC): head 255e6b4f on base d6f47cb4, one commit, `2 files
changed, 201 insertions(+), 4 deletions(-)`. No review, no inline comment, no comment by a person
(one Codecov comment). The PR fixes QubesOS/qubes-issues#9739, reported by rustybird and assigned
to our account. Main a9419362 (14 Dec) still has both hangs, and the branch merges cleanly there.
release4.3 has them too; the `qubes/backup.py` changes apply there, the test changes don't
(`TC_20_BackupTarget` isn't on that branch).

## What was wrong with the commit on the PR

1. Two problems in one commit ("A backup also hung when ...").
2. 191 added test lines for 14 changed non-test lines: a new class `TC_30_BackupTargetVM` whose
   `setUp` repeated `TC_20_BackupTarget.setUp`, three helpers, and tests that relied on sleeps.
3. A `Co-authored-by: sisyphus-dev-ai` trailer.

## What I wrote instead

Owner of the state: the `except`/`finally` pair of `Backup.backup_do()`, which takes the chain of
producer, queue, sender and target down.

1. `backup: close the target's stdin before waiting for it`. The `except` block waited for the
   target's `qubes.Backup` service before the `finally` block closed its stdin, and a healthy target
   exits only on EOF. The commit deletes that early wait (2 lines) and edits Marek's comment above
   it in place. The `finally` block already waits after closing stdin, so a target error still
   replaces the other exception, which is what Marek's 5e6ba4ff added the early wait for.
   `await vmproc_task`: 2 places on base, 1 on head. Three tests in `TC_20_BackupTarget`: a failing
   target is reported with its message (passes on main, guards what must stay), a source error ends
   the backup, a cancel ends it. `run_backup()` fails a test whose backup doesn't end in 10 seconds.
2. `backup: report write errors when the send queue is full`. When a write fails while ten chunks
   are waiting, `put(QUEUE_ERROR)` never returns, because the sender is gone. The commit starts that
   put as a task and gives it to `_cancel_on_error(send_task, ...)`, the helper the function
   already uses to cancel the producer when the sender fails (4 code lines and a comment). One test
   with a `/dev/full` target.

I had first planned to leave the second hang out as a tracker note. The plan round asked whether a
user can meet it, and it reproduced on the stock package: a target that runs out of space while
chunks are waiting. So it stays in the PR, as its own commit.

## The form of the second commit

Rounds 2 and 3 had a two-line check instead (`if not send_task.done()`), which two critics
preferred as the smaller change and one blocked twice, because it leaves one order: the source
fails or the user cancels while the queue is full, and the write then fails. I had kept the check
as long as that order was seen only in unit harnesses. Then I ran it on the stock package. With a
local target it hangs, and a second Ctrl-C hides the write error behind "Backup cancelled". With a
target qube it ends by itself, because the sender treats a `tar` killed by SIGPIPE as success and
takes the next chunk. The helper form covers both orders with two more lines and no branch, and it
is the mechanism the function already has for this, so it replaced the check.

## What stays out

Three things seen on the way are in `TRACKER-NOTE.md` and are not part of the PR.

## Size

`git diff --shortstat d6f47cb4`: before `2 files changed, 201 insertions(+), 4 deletions(-)`, after
`2 files changed, 96 insertions(+), 7 deletions(-)` (`qubes/backup.py` 8 and 5, tests 88 and 2).

## Proof

Run again on 14 Dec on a Qubes OS 4.3.2 lab: stock, the first commit, both commits, stock again,
with three failure cases to a target qube, two to a local target and four normal-use cases. Folder
`proof-for-publish/QubesOS__qubes-core-admin__1024`.

## Council

Plan round, two patch rounds and the shape round: see RESPONSES.md of each round and SUMMARY.md of
the lane.
