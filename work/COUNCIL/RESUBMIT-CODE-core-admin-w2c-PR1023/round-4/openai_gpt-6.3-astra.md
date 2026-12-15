BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject requests exceeding 1,024 keys immediately after listing them and before reading any values. The production diff does only that.
- State ownership | `QubesMiscAPI.qubes_features_request()` owns the request at `qubes/api/misc.py:45`. The limit is defined at line 33 and applied once at lines 59-63. No other production site counts, filters or schedules the same work.
- Existing helpers | Searched for feature limits, `len(keys)`, QubesDB listings and API validators. No existing feature count limit exists. The patch reuses `enforce()` at `qubes/api/__init__.py:345-355` and the fixtures at `qubes/tests/api_misc.py:50-71`.
- Tests and removals | Delete nothing. `test_004` at `qubes/tests/api_misc.py:150-164` verifies rejection without value reads, event dispatch or saving. `test_005` at lines 166-174 verifies acceptance at the limit. Removing enforcement and changing `<=` to `<` each failed only the corresponding test. Neither tests a guard alone.
- `test-copy` warning at `qubes/tests/api_misc.py:155-162` | Keep the assertions. Unlike the existing invalid-value tests, this case requires that no value be read. Extracting a helper would unnecessarily change existing tests.
- Public behaviour | Requests above 1,024 entries now fail with `ProtocolError`, including entries extensions would otherwise ignore. The initial listing and repeated requests remain unrestricted. No existing operator, default, policy or test changes.
- Round 3 | All three blockers are resolved. The commit attributes feature selection and saving correctly and reports the stall as a measurement. The installed handler digest matches tree `0fb89e09822be47545ee0c3ac2cf9115292731e3`. The supplied final package run accepted 70 and 1,024 entries and rejected 1,025 and 20,000 without storing test features. The supplied unit run passed all 23 tests. The shape and commit checks returned zero failures.

CHOICE: n/a

VERDICT: ship
