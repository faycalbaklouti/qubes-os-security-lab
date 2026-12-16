BLOCKING: none

NON-BLOCKING:
- `vmupdate/qube_connection.py:347-356` | The smallest fix is to accept the last word as progress only when it parses as a number between 0 and 100 inclusive, and treat other nonempty lines as text. The diff does only that.
- `QubeConnection._collect_stderr` owns `progress_finished` at `vmupdate/qube_connection.py:340,347,358-359`. Lines 349-352 parse and validate once; lines 360-362 publish progress. | Keep these together. The shape warning at line 354 reflects three existing `FormatedLine` calls on both base and head: rejected stderr, stderr after completion and stdout. No duplicate validation was added.
- I searched `vmupdate/` for progress parsing, range constants, `isfinite`, notification constructors and test fixtures. | Keep `_limited_lines`, `ProcessResult.sanitize_output` and `StatusInfo.updating`. None validates percentages. `TestVM` and `test_agent` in `vmupdate/tests/conftest.py` provide no stderr reader fixture.
- `vmupdate/tests/test_qube_connection.py:117-152` | Delete neither case. Both exercise observable notifications through `run_entrypoint`, including recovery after invalid input and text after 100. Neither merely exercises a guard.
- `vmupdate/qube_connection.py:349-359` | The inclusive comparison rejects nonfinite and out-of-range values. The existing `== 100.0` completion rule, bare and prefixed numbers, defaults and existing tests remain unchanged. No other public behaviour changes.

CHOICE: n/a

VERDICT: ship
