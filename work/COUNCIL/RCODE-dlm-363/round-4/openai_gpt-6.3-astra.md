BLOCKING: none

NON-BLOCKING:
- `qui/updater/progress_page.py:281` | Catch `OverflowError` alongside `ValueError` so an infinite progress value skips one line and the reader continues. This is the only production change.
- `qui/updater/progress_page.py:262-288` | `handle_err_line()` owns progress conversion at line 274, schedules the row and total updates at lines 275-279, and handles completion at lines 285-288. `read_stderrs()` owns iteration. No duplicate filter or scheduling path was added.
- `qui/updater/tests/test_progress_page.py:456-469` | Keep the setup despite the `test-copy` warning. I searched for `ProgressPage` constructors, progress fixtures, `int(float(`, `isfinite` and `OverflowError`. No shared page fixture or equivalent conversion helper exists. The test reuses `real_builder`, `updateable_vms_list`, the widget fixtures and `run_coroutine` from `qui/updater/tests/conftest.py`. The [existing test](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/updater/tests/test_progress_page.py#L418-L445) uses the same constructor and immediate callbacks.
- `qui/updater/tests/test_progress_page.py:470-485` | Keep both assertions. The first checks that invalid input preserves 42% progress. The second checks that another qube's subsequent success reaches its row. Neither merely exercises a guard. The existing test at line 230 mocks out the reader.
- Tree `f97668588633a3800c426f279ca6a8b58eba5f47` | No operators, defaults, existing tests or public interfaces change. The existing `try` now catches `OverflowError` across lines 272-279. No hunk, branch or test needs removal. Both patched file hashes match the supplied diff. Tests were not rerun for this static review.

CHOICE: n/a

VERDICT: ship
