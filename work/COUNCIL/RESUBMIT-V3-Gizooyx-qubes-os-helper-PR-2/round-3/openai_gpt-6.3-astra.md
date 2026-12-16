BLOCKING: none

NON-BLOCKING:
- Smallest fix: extract only the requested literal name, reject archives that fail inspection or contain links or special files, and filter formula names supplied by the qube. | Keep all three changes. The supplied live traces demonstrate a separate failure for each.
- `qubes_helper/core.py:163,189-195` owns archive inspection and extraction. `qubes_helper/core.py:69,144,157-159` owns formula name filtering. `qubes_helper/tabs/salt_formulas.py:154` selects the remote policy; line 168 retains the local default. Lines 189-192 schedule copies without repeating either check. | Keep these owners. No duplicate filtering or scheduling was added.
- I searched both production files and `tests/test_core.py` for quoting, formula validators, detection, extraction and archive fixtures. `_shquote` at `core.py:23` and `formula_scan_snippet` at line 133 already handle quoting and discovery. Neither existing regex at lines 70-71 excludes leading underscores. | Keep the separate name pattern and reuse of the existing helpers.
- `tests/test_core.py:215-226,542-579` checks the returned lists and filesystem effects using the existing scan class and `_run_against_local_archive` at line 490. | Delete no tests. None checks only a guard. The formula test cannot exercise its new keyword on the base, but the partial revert in `arms.out` independently confirms that removing the filter fails the test.
- `qubes_helper/core.py:69,158-159,189-195` also excludes otherwise usable remote names outside the pattern and refuses archives containing legitimate hard links or special files anywhere. The refusal message changes. Local detection, ownership, permissions, sudo selection and existing tests remain unchanged. | Keep these restrictions and state both compatibility costs. The supplied results show 123 passing tests and confirm that local `_foo` remains visible.

CHOICE: n/a

VERDICT: ship
