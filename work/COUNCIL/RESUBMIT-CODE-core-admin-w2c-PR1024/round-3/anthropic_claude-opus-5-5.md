BLOCKING: none

NON-BLOCKING:
- **Commit 1 leaves Marek's comment half wrong.** The block above the deletion still says "in such a case this await will raise exception, covering CancelledError". 5e6ba4ff wrote that sentence for two awaits: `vmproc_task`, then `send_task`. When `vmproc_task` failed, `send_task` was cancelled, so `await send_task` now raises the `CancelledError` itself. The `finally` block does the covering, and the comment glued underneath reads as a second, separate paragraph. | Edit Marek's sentence in place instead of stacking a second comment: `# self._cancel_on_error call above); in such a case this` / `# await, or the one on vmproc_task in the finally block (after` / `# closing the target's stdin), will raise exception, covering` / `# CancelledError - this is intended behaviour`. Then drop the two added lines. If C4's rule of no parenthetical still applies, use "…or the await on vmproc_task in the finally block, which runs after closing the target's stdin, will raise…".
- **Commit 1 message, cause sentence (T7 scope, S4).** "backup_do() waits for the target's qubes.Backup service before closing its stdin." This reads as always true, but on success `backup_do()` closes stdin first. | Write "On an error, backup_do() waits for the target's qubes.Backup service before closing its stdin."
- **Commit 2 message uses two terms for one queue (W9).** The subject says "the send queue" and the body says "the queue of chunks". | Write "A backup hangs when writing it fails while the send queue is full."
- **Commit 2 message, "Skip QUEUE_ERROR when send_task is done." (S8, elliptical: it is the put that gets skipped, not the marker).** | Write "Queue QUEUE_ERROR only while send_task runs."
- **Commit 2 subject is wider than what it fixes.** "report write errors when the send queue is full" doesn't hold when the source fails or the user cancels first and the write then fails (tracker note item 1). The commit body is accurate, so this is a scope note for the PR text, not for the commit. | State that order as the one limitation in the PR description, as FACTS.md plans to.
- **Signatures.** Both commits show `%G? = N`. | The judge signs at submission (C5.4) and pushes only tree 427ffeba, after the comment fix above gets its own shape review.

CHOICE: Keep the two-commit form with the two-line `if not send_task.done()` guard. The alternatives are the head's `asyncio.wait` on a put task or the tracker's put-task-and-cancel form.

The trade-off is a remaining check-then-wait window, already on main and not seen on the built package, against a new task and branch. Maintainers take the smaller change that fixes the failure reproduced live (S3, stock against both commits). Evidence: the guide's §5 (median 5 non-test lines) and §8, marmarek's "excessive micro-optimization" and less-code review on https://github.com/QubesOS/qubes-core-admin/pull/999, and C3.8 (c) for a residual that is also on main. Folding the `tests:` commit into the fix matches C4.7: the split is done only when asked, as ben-grande did on https://github.com/QubesOS/qubes-core-admin/pull/1006. Keeping test_030, which passes on main, is right because it guards the behaviour of 5e6ba4ff that commit 1 touches. The `backup:` prefix has precedent in Marek's 5e6ba4ff, ec10371a and 8a04abe4 and Rusty Bird's commit, which answers the checker's prefix WARN.

All six blocking points from round 2 have an answer:
- **G1:** a tracker item, with evidence from main and the lab.
- **G2, N1:** the stand-in target now reads the directory line first, and 200 of 200 stress runs pass.
- **G3:** the cancel test is bounded by `wait_for(cancel_backup(), 10)`.
- **O1:** lab-results.txt has the stock, pr1024a and pr1024 runs with sha256 sums. S3 hangs on pr1024a and ends on pr1024.
- **O2, G4, N5:** the `tests:` commit is folded into the fix.

VERDICT: ready after the non-blocking changes
