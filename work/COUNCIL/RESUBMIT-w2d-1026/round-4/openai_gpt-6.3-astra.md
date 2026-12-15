BLOCKING: none

NON-BLOCKING:
- The smallest fix is to let the restore disposable read `default_template` and `default_dispvm` from dom0 when resolving missing templates. | Keep both rules. The production diff does only that.
- `qubes-rpc-policy/85-admin-backup-restore.policy:17-18` owns the permissions. `BackupRestore.restore_info_verify()` in `qubesadmin/backup/restore.py:1716-1733` selects the property before checking the restore options. | Each rule matches a distinct argument. Neither duplicates the selection logic. No other hunk computes, filters or schedules it.
- I searched `TC_00_RestoreInDispVM` and `BackupTestsMixin` for existing backup, removal, restore and checksum helpers. `qubes/tests/integ/backupdispvm.py:167-191` reuses those helpers and the command pair from `qubes/tests/integ/backup.py:745-763`. | Keep the direct assertions. `assertCorrectlyRestored()` expects the original template, whereas this test requires a replacement.
- The new test checks the restored template and private volume. The supplied integration logs show failure on stock, success after rebuilding and failure again on stock. | Delete no hunk, branch or test. Neither assertion merely exercises a guard. The private volume marker matters because `create_backup_vms()` leaves the custom qube's volume unfilled.
- The tagged disposable learns which qubes are the defaults. No operator, default or existing test changes. The new test adds one restore per tested template. | Keep the scope explicit: the mixed-backup logs show that the ordinary qube and its data return, but named disposable creation remains denied. The existing basic integration test timed out and provides no result.

CHOICE: n/a

VERDICT: ship
