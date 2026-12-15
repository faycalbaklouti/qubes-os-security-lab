1. The smallest fix for the reported symptom (qubes-issues#9739, the hang on a source error or a cancel) is to delete `if vmproc_task: await vmproc_task` from the `except` block of `backup_do()`. The `finally` block already waits for the target after it closes the target's stdin. Commit 1 does only that, plus the reworded comment and its tests. Commit 2 fixes a second hang: a write error while the send queue is full. That hang exists on main today, the lab saw it on the stock package (S3, L1, L2), and the first commit alone doesn't end it (S3, unit arm B). It is a separate change in a separate commit, which matches the repository's practice of "separate commits only for separate changes" (client #499, cited in the guide's section 5). I checked the new form for correctness in each order:
   - **Sender failed before the `except` block runs:** `_cancel_on_error(send_task, put_task)` sees a finished future and cancels the put at once. `await send_task` then raises the write error.
   - **Sender fails while the put waits:** the helper cancels the put when the sender fails, and the test of commit 2 covers this order.
   - **Sender ends without an error:** this is only possible after it has taken `QUEUE_ERROR`, or a `QUEUE_FINISHED` that was queued just before a late cancel. Every `get()` wakes a waiting put, so no put is left behind.
   - **Second cancel during `await send_task`:** it cancels `send_task`, and the helper's bare `except` cancels the put.
   - **Target fails:** the `finally` block's `await vmproc_task` still replaces `CancelledError`, as unit arm D shows.
   - **Leftover tasks:** a cancelled task that nobody awaits gives no "exception never retrieved" warning.

   upstream main has no commits to `qubes/backup.py` or `qubes/tests/backup.py` since d6f47cb4, so nothing conflicts.

2. `Backup.backup_do()` owns the state: the send queue, the chain of tasks and the target's stdin. Places in the diff that schedule the same thing:
   - **`qubes/backup.py:936`:** existing, `_cancel_on_error(vmproc_task, send_task)`.
   - **`qubes/backup.py:951`:** existing, `_cancel_on_error(send_task, inner_archive_task)`.
   - **`qubes/backup.py:958-961`:** new, `put_task` plus `_cancel_on_error(send_task, put_task)`. It is the same mechanism as line 951, for the last wait on the sender. It is not a second mechanism.
   - **`qubes/backup.py:980-981`:** existing, the `finally` wait on `vmproc_task`. After commit 1 it is the only wait on the target. Before, two places did that wait.
   - **Tests:** the 10-second limit is set in two places. One is `run_backup()` (`qubes/tests/backup.py:182-193`). The other is `asyncio.wait_for(cancel_backup(), 10)` in `test_032` (about line 315). `test_032` has to cancel from outside `backup_do()`, so it can't go through `run_backup()`.

3. Existing pieces the diff reuses:
   - **Already used:** the helper `_cancel_on_error()` (`qubes/backup.py:811`, from d4e91209), the constant `QUEUE_ERROR`, the `finally` wait on `vmproc_task`, and the `TC_20_BackupTarget` fixture (`setUp`, `no_header`, `run_backup`).
   - **`run_backup()` pattern:** its `asyncio.wait([task], timeout=...)` is the pattern of `qubes/tests/api.py:232` and `qubes/tests/api_admin.py:1833`.
   - **What I searched:** `qubes/tests/__init__.py` for a timeout helper for coroutines (none, only `wait_for` at the call sites), and `qubes/tests/backup.py` on base for a mock of a target qube's `run_service` (none; the `api_admin.py` backup tests mock `run_service` only to assert calls). `set_target_vm()` is the one new fixture, and four tests use it.

4. Nothing I would delete.
   - **`test_030` (target error):** it passes on base, so it is a regression test for Marek's "report the target's error" behaviour, which the removed line existed for. Arm D shows it catches a real break.
   - **`test_031`, `test_032`, `test_040`:** each fails before its fix (arms A and B) and passes after it (arms C and S).
   - **`test_031` and `test_032`:** they reach the same removed line. But they cover the two user-visible triggers that the commit message names (source error, and the cancel report #6537). Keep both.
   - **Guard-only tests:** none of the tests only reaches a guard. `test_040` uses the order that the `send_task.done()` check misses, and that check fails it (arm G). So the check is not the better form: L2 shows the stock package hanging in that order, and arm G shows the check form doing the same put as stock there. Its two lines would be a second mechanism beside `_cancel_on_error()` that covers less.

5. What changes beyond the bug:
   - **Operators, defaults, API:** none.
   - **Public behaviour:** only the intended one. On an error, the target's stdin is closed before the target is awaited. On a full queue, the error marker no longer blocks a failed sender.
   - **Existing tests:** all of them now run under the 10-second limit in `run_backup()`, which is harmless. Two existing test lines are removed: the class docstring and the unbounded `run_until_complete`.
   - **Order of the reported error:** on a source error, `send_task` is now awaited before the target. The `finally` block still lets a target error win, so the reported error doesn't change in any case the lab or the unit arms ran.

BLOCKING: none

NON-BLOCKING:
- Commit 1 message, the paragraph "run_backup() in the tests now limits a backup to 10 seconds, so a hang fails the test." | It describes the tests rather than the bug. Dropping it brings the body to about the guide's p90 of 9 lines.
- `qubes/tests/backup.py:154`, the class docstring edit ("local backup file" to "backup target") | It accounts for one of the two lines behind the `old-tests` WARN. It is optional: the line is accurate now, and dropping it is also fine.
- `_cancel_on_error()` docstring, "The chain is: _wrap_and_send_files -> SendWorker -> vmproc" | The new third use (sender to error-marker put) isn't in the chain the docstring describes. That is acceptable as it is; the docstring doesn't need to change for this PR.
- Round 3 G1 and G2 | Both are resolved on this tree. G1: arm G fails and the head passes, and L2 runs on stock and on both commits. G2: arm D fails with "backup_do() did not end". I found no open round-3 point.

CHOICE: n/a

VERDICT: ship
