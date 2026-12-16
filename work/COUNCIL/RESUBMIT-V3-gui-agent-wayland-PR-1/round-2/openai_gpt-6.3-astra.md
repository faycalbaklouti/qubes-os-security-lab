BLOCKING: none

NON-BLOCKING:
- The smallest fix is to restore the saved length after `wl_array_add()` succeeds, before `read()` can return `EAGAIN`. The diff does only that. | Keep `cbits/qubes_clipboard.c:74-75`. The comment explains why the assignment is necessary.
- `qubes_on_clipboard_data()` owns the accumulated length. The only new write is at `cbits/qubes_clipboard.c:75`. The existing write at line 120 advances it after a successful read. | Keep both. They serve different purposes. The patch duplicates no calculation, filter or scheduling logic.
- I searched the supplied source for `wl_array_add`, `clipboard_data->size`, `QUBES_MIN`, `MAX_CLIPBOARD_MESSAGE_SIZE`, reserve helpers and test fixtures. The existing saved length at line 68 and bounds at lines 71 and 81 suffice. The other allocation at line 147 reserves a header that is actually written. | No helper or additional change is needed. No test fixture was included in the supplied files.
- No hunk, branch or test needs removal. The patch adds no guard-only tests and changes no existing tests, comparison operators, defaults, size limits or public behaviour beyond the clipboard bug. | Both source blob hashes match the patch. This was a static review; no runtime tests were run.

CHOICE: n/a

VERDICT: ship
