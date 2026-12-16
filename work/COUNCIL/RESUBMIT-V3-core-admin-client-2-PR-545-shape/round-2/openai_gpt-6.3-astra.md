BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remember failed extractions and imports in `cleanup_tar2()` and exit nonzero after processing the remaining archives. The diff does only that.
- State ownership | `qubesadmin/backup/restore.py:433` initializes the worker’s failure flag, `:539-542` records failures, `:478-480` reports them, and `:560` clears the completed importer. No duplicate failure accumulator.
- Existing helpers | Searched for `ExtractWorker3`, `cleanup_tar2`, `check_processes`, `import_process`, `QUEUE_FINISHED`, `_save_qubes_xml` and archive fixtures. The existing process check at `:624-655` runs before final cleanup and can miss a late import failure. The tests reuse `TC_00_BackupRestore`, its temporary directory and `_save_qubes_xml`.
- Deletions | None. `qubesadmin/tests/backup/restore.py:152-163` checks failure and continued extraction. `:165-170` checks an import failure after the stream is consumed. Neither merely exercises a guard.
- Scope | The expanded condition at `qubesadmin/backup/restore.py:539-541` includes forced cleanup and nonzero importer exits. No defaults or existing assertions change. The shape warning concerns the expanded import at `qubesadmin/tests/backup/restore.py:31-32`. Exceptions swallowed inside `_handle_volume_data()` at `:1973-1975` remain outside this fix.
- Reviewed tree | `00e97786f274ffc44ec1f58fa4b49ca8b2bc3360`. Both source files match the patch’s final blob hashes. Static review only.

CHOICE: n/a

VERDICT: ship
