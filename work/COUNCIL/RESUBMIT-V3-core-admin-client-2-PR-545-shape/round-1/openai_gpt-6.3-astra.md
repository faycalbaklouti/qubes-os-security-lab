BLOCKING:
- `qubesadmin/tests/backup/restore.py:173-182` (`test_032_extract_terminated`) and `:24` (`import subprocess`) | The test installs an already finished `true` process, calls cleanup directly and asserts the new flag. It passes even if `run()` stops reporting failures. It exercises the `terminate` guard, not the worker's exit status (C4.3). | Keep the production condition and tests 030 and 031. The forced cleanup case loses its isolated flag check.

NON-BLOCKING:
- The smallest fix is to remember extraction and import failures in `cleanup_tar2()` and exit nonzero after processing the remaining archives. | The production diff does only that.
- `qubesadmin/backup/restore.py:433,478-480,539-542,560` | `ExtractWorker3` owns the accumulated failure. Its constructor initializes it, `cleanup_tar2()` records it and clears the completed importer, and `run()` consumes it. No duplicate computation.
- Searched `qubesadmin` for `ExtractWorker3`, `cleanup_tar2`, `import_process`, `QUEUE_FINISHED`, `_save_qubes_xml` and tar archive builders. | Keep the existing `TC_00_BackupRestore` fixture, queue sentinel and `_save_qubes_xml` handler. `check_processes()` at `:624-655` checks for early failures but cannot replace the check after joining the importer.
- `qubesadmin/backup/restore.py:539-548` | The added `or` conditions cover forced cleanup and failed imports even when tar succeeds. Both existing callers already reject nonzero exits (`:1456,1643`). No defaults or unrelated public behavior change. The shape warning concerns an expanded import at `qubesadmin/tests/backup/restore.py:32-33`; no existing test changed.

CHOICE: n/a

VERDICT: shrink
