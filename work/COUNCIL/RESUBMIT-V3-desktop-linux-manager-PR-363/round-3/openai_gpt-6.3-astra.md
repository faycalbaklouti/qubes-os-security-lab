BLOCKING: none

NON-BLOCKING:
- The smallest fix is to catch `OverflowError` alongside `ValueError` in `qui/updater/progress_page.py:281`, which is the only production change. | Keep it.
- `ProgressPage.handle_err_line()` owns progress parsing. It converts the value at line 274, schedules the row update at 275, computes the total at 276–278 and schedules it at 279. The existing handler at 281–282 skips malformed lines. | No duplicate calculation, filter or scheduling path to remove.
- I searched `qui/updater/` for `int(float(`, `OverflowError`, `handle_err_line`, `read_stderrs`, `_sanitize_line` and progress fixtures. The conversion occurs once. `tests/conftest.py:30,85,239` supplies `run_coroutine`, `real_builder` and `updateable_vms_list`. | Keep the existing helpers and fixtures.
- `qui/updater/tests/test_progress_page.py:453–485` checks that the first row retains 42% and the second records success. The existing test at line 230 mocks the reader, so it cannot catch this regression. | Keep both assertions. No guard-only test or redundant hunk to delete.
- No operators, defaults, finite-value conversions or existing tests change. The exception clause covers the existing `try` block at lines 271–279. | No further change. Reviewed tree `f97668588633a3800c426f279ca6a8b58eba5f47`; `git diff --check` passed. Tests were not rerun during this review.

CHOICE: n/a

VERDICT: ship
