BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove the early wait for the target and let sender failure cancel a pending error marker. The two commits do only that for the two reproduced hangs.
- State ownership | `Backup.backup_do()` owns the queue and task chain. `qubes/backup.py:936,950-952,959-962` link target to sender, sender to producer, and sender to error marker respectively. Each cancels a different task. Lines 969 and 972 await the sender on mutually exclusive paths. Lines 975-981 close the output before the sole remaining target wait.
- Existing helpers | I searched `qubes/` for `_cancel_on_error`, `QUEUE_ERROR`, cancellation helpers and backup fixtures. The change reuses `qubes/backup.py:811-823` and `TC_20_BackupTarget` at `qubes/tests/backup.py:153`. Keep the helper form: the two-line check fails unit arm G, and L2 reproduces the missed ordering on the stock package.
- Deletions and tests | None. `qubes/tests/backup.py:268-334` checks target error precedence, source failure, cancellation and a write failure with a full queue. None tests only a guard. Arm D confirms that the revised timeout at lines 185-193 fails a hung backup even when cancelling it produces the expected exception.
- Scope | No production operators, defaults, queue limits or success behaviour change. Existing tests retain their assertions. The shared test runner gains a 10-second deadline, and the fixture description now includes qube targets. Both round-3 blockers are resolved on tree `250e367ed3c8a4e22a6cd2415d6bbb89cc84184e`.

CHOICE: n/a

VERDICT: ship
