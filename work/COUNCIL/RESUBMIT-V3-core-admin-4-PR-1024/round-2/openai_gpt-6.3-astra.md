BLOCKING: none

NON-BLOCKING:
- The smallest fix is to wait for the target only after closing stdin and let sender failure cancel a blocked error notification. | The production diff does only that.
- `Backup.backup_do()` owns shutdown. `qubes/backup.py:936,950–952,959–962` schedule cancellation for three distinct tasks: the sender, archive producer and error notification. Lines 969 and 972 await the sender on mutually exclusive paths. | Keep the single target wait at line 981, after the close at lines 975–978.
- I searched for `_cancel_on_error`, `QUEUE_ERROR`, `QUEUE_FINISHED`, both task waits and the backup test fixtures. | Keep the existing helper at `qubes/backup.py:811–823`, the queue handling at lines 132–134 and `TC_20_BackupTarget` at `qubes/tests/backup.py:153`.
- The tests at `qubes/tests/backup.py:268,282,294,319` check target error reporting, source error propagation, cancellation and write failure with a full queue. | Delete none. Each checks observable behaviour. The separate cancellation driver at lines 303–317 must cancel a running backup.
- The shared test runner at `qubes/tests/backup.py:181–193` introduces a ten-second timeout for existing callers. | Keep it so a regression fails the test instead of hanging the suite. Existing assertions, production operators, defaults and public error messages are unchanged.

CHOICE: n/a

VERDICT: ship
