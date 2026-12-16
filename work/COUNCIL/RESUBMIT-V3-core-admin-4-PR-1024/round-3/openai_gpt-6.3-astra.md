BLOCKING: none

NON-BLOCKING:
- Smallest fix | Close the target’s stdin before waiting for it, and cancel the pending error notification if the sender fails. Both changes address a distinct wait that can hang `backup_do()`.
- State ownership | `Backup.backup_do()` owns cleanup. `qubes/backup.py:959–962` schedules the error notification and its cancellation once. Lines 969 and 972 await the sender on mutually exclusive paths. Lines 975–981 close the output and wait for the target once. The early target wait is gone.
- Reuse | Searched `_cancel_on_error`, `QUEUE_ERROR`, `QUEUE_FINISHED`, `run_backup` and `set_target_vm`. The existing helper at `qubes/backup.py:811–823` handles cancellation at lines 936, 951 and 961 for three distinct tasks. `SendWorker.run()` already consumes the sentinel at line 133. The tests reuse `TC_20_BackupTarget` and its setup at `qubes/tests/backup.py:153–179`.
- Deletions | None. Tests 030, 031, 032 and 040 cover target error reporting, source error reporting, cancellation and write failure with a full queue respectively. None tests only a guard. Test 032 needs control of the running backup to cancel it after the producer starts.
- Scope | No production operator, default, queue capacity, permission or error message changes. `qubes/tests/backup.py:154,185–193` broadens the fixture description and adds a ten-second timeout to existing `run_backup()` callers. Existing assertions remain intact. Reviewed tree `250e367ed3c8a4e22a6cd2415d6bbb89cc84184e`; tests were not rerun in this review.

CHOICE: n/a

VERDICT: ship
