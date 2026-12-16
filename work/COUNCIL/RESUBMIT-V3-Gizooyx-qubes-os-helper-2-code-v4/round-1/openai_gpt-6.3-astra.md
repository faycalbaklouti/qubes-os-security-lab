BLOCKING: none

NON-BLOCKING:
- Scope | The smallest fix is to extract only the requested name after a successful check for plain files and directories, and accept only plain formula names from a qube. The diff does only that.
- Ownership | `qubes_helper/core.py:163-195` owns extraction. Lines 189-193 check member types once, and line 195 selects the requested name. `detect_formulas()` at `core.py:144-160` owns name filtering, using the pattern at line 69. `qubes_helper/tabs/salt_formulas.py:154` selects the remote policy without duplicating it.
- Reuse | I searched both production files and `tests/test_core.py` for name validators, tar commands, scanner calls and archive fixtures. Keep `_shquote()`, `formula_scan_snippet()` and `_run_against_local_archive()`. Neither existing formula pattern at `core.py:70-71` requires an alphanumeric first character.
- Tests | Keep all four at `tests/test_core.py:215-223,539-575`. They check returned names, extracted contents or filesystem effects. None merely exercises a guard. `arms.out` records 123 passing tests and one distinct failure per partial revert. The formula test's failure on base alone would be insufficient because the old signature lacks `untrusted`.
- Compatibility | The remote list excludes dotted names, spaces and leading punctuation. Archives containing legitimate hard links or special files are refused as a whole. Both restrictions follow the stated policy. Local detection at `salt_formulas.py:168`, the sudo default, shell error settings and existing tests remain unchanged.

CHOICE: n/a

VERDICT: ship
