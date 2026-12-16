BLOCKING: none

NON-BLOCKING:
- Reject requests with more than 1,024 keys before reading any values. The production diff does only that. | Keep the check in `QubesMiscAPI.qubes_features_request`, which owns the request list at `qubes/api/misc.py:59`. Lines 60–63 check its size once against the constant at line 33. No other code computes or enforces the limit.
- I searched `qubes/` for feature limits, `len(keys)`, `/features-request/`, `enforce` and `configure_qdb`. | Keep the existing `enforce` helper at `qubes/api/__init__.py:345` and the fixtures at `qubes/tests/api_misc.py:50,62`. I found no existing feature count limit.
- Both tests fail on the base and full revert because the constant is missing, before either calls the handler. The separate mutation runs in `unit-arms.txt:2,4` establish the intended behavior. | Keep both tests. Removing the check fails only `test_004` at `qubes/tests/api_misc.py:150`; changing `<=` to `<` fails only `test_005` at line 166. Neither merely exercises a guard. The repeated setup at lines 151–155 and 167–171 follows the neighboring fixture pattern ([#907](https://github.com/QubesOS/qubes-core-admin/pull/907)).
- The limit applies to all requested keys, including those extensions would ignore. It bounds per-request value reads, not the initial key listing or repeated calls. | No further change. Exactly 1,024 entries remain valid. No existing operator, default, test or unrelated API behavior changes.

CHOICE: n/a

VERDICT: ship
