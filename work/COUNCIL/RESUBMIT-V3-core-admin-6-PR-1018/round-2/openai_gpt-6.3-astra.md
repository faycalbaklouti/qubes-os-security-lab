BLOCKING: none

NON-BLOCKING:
- Restoring the missing header and five state descriptions is the smallest complete fix. The file matches `16d5a733` byte for byte. | Keep all nine lines at `qubes/vm/qubesvm.py:2350-2358`.
- `QubesVM.get_power_state()` owns the table at `qubes/vm/qubesvm.py:2345`. No added line computes, filters or schedules state. The borders at lines 2350, 2352 and 2365 open the table, separate the header and close it. | Keep all three despite the duplication warning.
- I searched `qubes/vm/`, `doc/` and `qubes/tests/vm/` for power-state definitions, table headings, constants and fixtures. `doc/qubes-vm/qubesvm.rst:4-6` already renders the docstring through autodoc. | No additional helper or fixture is needed.
- The recorded Sphinx builds show zero tables before, one table with ten rows after, and zero after reverting. | Delete no hunk, branch or test. There are no guard-only tests.
- Only the documentation changes. Operators, defaults, runtime return values and existing tests are unchanged. | No further change.

CHOICE: n/a
VERDICT: ship
