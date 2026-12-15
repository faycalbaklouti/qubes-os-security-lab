1. The smallest fix is to make `_get_template_feature_options()` reject any text after the first `+` other than `deferred`. The diff does only that. It touches one function in `qubes/api/admin.py` (+5 -2, lines 1425-1436) and adds one test. In that function, `active = False` moves out of the `if` because `enforce()` already ends the call otherwise. `test_313` has a mutation check for this: mutation 1, `'active' != 'deferred'`, in `unit-arms.txt`.

2. `QubesAdminAPI._get_template_feature_options()` (`qubes/api/admin.py:1425`) owns the state. It is the only place that splits the argument, and both handlers call it (`admin.py:1450` and `:1509`). The comparison `untrusted_options == "deferred"` was in 1 place on base and is in 1 place on head (`admin.py:1430`). No other hunk computes, filters or decides `active`. The test loop (`qubes/tests/api_admin.py:2028-2039`) only drives the two handlers through that one parser.

3. The patch already reuses `self.enforce(predicate, reason=...)` (`qubes/api/__init__.py:345`). Its reason text follows the one sibling that checks `+` options, `vm_shutdown`, which writes `reason="Argument must match: ..."` (`admin.py:1280-1283`, merged code by Ben Grande). I searched `admin.py` for `enforce(`, `enforce_arg(`, `must match` and `_get_template_feature_options`. I searched `qubes/tests/` for `deferred`, `active_template` and `CheckWithTemplate`.
   - The setup reuses the existing fixtures: `self.template`, `self.app.add_new_vm` and `call_mgmt_func`.
   - On main, no API test covered `+deferred`. c62902d2 added the parser without one, and grep finds `deferred` in `api_admin.py` only in the new test. So the positive half of `test_313` repeats nothing.
   - I found no helper for "split on `+` and check the options" that both this parser and `vm_shutdown` could use. Adding one would be new machinery.

4. Nothing needs deleting. The `+invalid` assertion tests a behaviour (the request is rejected), not a guard. The `+deferred` assertion pins the value from the template, which is the behaviour the moved `active = False` could break. `assertFalse(self.app.save.called)` matches the pattern of tests 310-312. The test has 20 lines against 5 non-test lines, well under the 60-line test-ratio threshold. Running the loop over both methods is a little more than the minimum, because both share one parser, but the commit message names both methods.

5. Only the bug changes. Every argument with text after `+` other than `deferred` now gets `ProtocolError` instead of the active-template value. That covers `feature+`, `feature+x` and `feature+deferred+x`. It also covers `missing+x`, which now answers `ProtocolError` instead of `QubesFeatureNotFoundError` (shown in `scratch-forms.txt`).
   - These are unchanged: the plain argument, `+deferred`, a missing feature with `+deferred`, the empty name `+deferred` (still `QubesFeatureNotFoundError`), the other `CheckWith*` handlers, the order of the permission event, and the defaults.
   - No existing test was edited.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/api_admin.py:2028-2031`, the loop over both methods | Both methods go through one parser, so one method would show the behaviour. Keep the loop, because the commit message names both methods and it costs 4 lines.
- The live run on the installed `qubes-core-dom0` package is still listed as not done (`CONTEXT-rev.md`) | This doesn't change the tree. Under the end-to-end rule, the item shouldn't go out until that run is in the proof folder.

CHOICE: n/a

VERDICT: ship
