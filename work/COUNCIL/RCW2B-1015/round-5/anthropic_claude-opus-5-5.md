1. The smallest fix adds one comparison to `DispVM.is_preload_outdated()`, so that a waiting preloaded disposable whose firewall rules differ from its disposable template's counts as outdated. `request_preload()` already discards such a disposable and starts a normal one instead. The diff does only that: `qubes/vm/dispvm.py:626-627`, plus one assertion block in the existing unit test and one integration test. It adds no handler, no tag code and no new constant.

2. `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py:600`) owns the state. The diff computes the firewall difference in one place only, `qubes/vm/dispvm.py:626-627`. The two callers are unchanged and get the new reason through the function: `refresh_outdated_preload()` at `qubes/vm/mix/dvmtemplate.py:738` and `request_preload()` at `qubes/vm/mix/dvmtemplate.py:771-782` (the log line "has firewall: rules" comes from the existing loop). Only the tests repeat it: `qubes/tests/vm/dispvm.py:1196-1200` and `qubes/tests/integ/dispvm.py:1831-1852`.

3. I searched `qubes/` for `firewall !=`, `firewall ==`, `.firewall.rules ==`, `firewall.clone` and `is_preload_outdated`. I also checked `qubes/firewall.py` for `__eq__`, `load_defaults` and `clone`, and the history of `Firewall.__eq__`.
   - `Firewall.__eq__` (`qubes/firewall.py:460`, from Marek's b4ad5f01 "firewall: add clone and comparing methods") already compares the rule lists, and the diff reuses it.
   - `Firewall.clone()` at `qubes/vm/dispvm.py:441` is the copy that this comparison checks against.
   - No other firewall comparison exists in `qubes/`.
   - The test fixtures are reused rather than copied: the existing `test_024_is_preload_outdated` with its `is_outdated` mocks, `Firewall.load_defaults()` to restore the rules, and the `TC_21_DispVM_Preload` helpers (`wait_preload`, `get_feat_preload`, `log_preload`).
   - The integration test has the same shape as Ben Grande's `test_020` and `test_021`. Both of his precedent commits (f03fe7bc, 48e1693c) added an integration test for each new reason.

4. I would delete nothing.
   - The 3-line hunk is the fix itself.
   - The unit block (`qubes/tests/vm/dispvm.py:1196-1200`) asserts the function's return value. It fails without the fix in both `main` and `release4.3` (`unit-arms.txt`).
   - `test_022` asserts behaviour: which disposable a request gets. It failed on the stock runtime twice (`disp4368`, `disp8593`) and passed with the commit, with `test_021` passing beside it.
   - No test exercises only a guard. The one line that doesn't test the bug is the final `await self.wait_preload(preload_max)` at `qubes/tests/integ/dispvm.py:1851`, which checks the refill. It copies `test_021`, and it's the only check that preloading still works after a firewall-caused discard. Keep it.
   - The missing early return differs from the three checks above it. That's justified by pylint R0911, and it means both reasons can be reported together. That's not a removal.

5. Changes beyond the bug:
   - No operator, default, API or existing test changes, and the existing assertions in `test_024` are untouched. The full suite gives the same results on `main` and on the commit (14 failed, 36 errors in both). black, pylint and mypy are clean.
   - One public effect goes beyond the reported symptom: the comparison includes rule comments. A preloaded disposable is now also replaced when only a comment differs, or when its copied rules no longer match after something else changed them.
   - The second effect is the qubesd restart case. Without #1000, a preloaded disposable of a disposable template with custom rules is discarded once after a qubesd restart. That costs one slow normal disposable and is safer, since it closes the restart gap rather than widening it. This case is still not run live.
   - A rule that expires while a preloaded disposable waits is still not detected. That's an existing limit (#999), and the change doesn't make it worse.
   - The existing refresh paths (property change, volume change) now also discard disposables with a different firewall, which is the intended effect.

BLOCKING: none

NON-BLOCKING:
- The qubesd restart live case listed as "still to run" in `CONTEXT-rev.md` | Run it in two arms before the PR is updated, and state the one-time discard after a restart in the PR text. It doesn't affect this tree.
- Third paragraph of the commit body ("Waiting disposables aren't refreshed…") | Keep it. It answers the question a reviewer who knows f03fe7bc would ask (why no `firewall-changed` handler). The open design question about refreshing at once belongs in the PR text, not in the commit.
- The `is_preload_outdated` docstring ("Show properties that differ") and the reason string at `qubes/vm/mix/dvmtemplate.py:744` ("of outdated volume(s) or property(ies)") were already incomplete before this change (they leave out features too) | Leave them as they are. Editing them would add lines beyond the bug.

CHOICE: n/a

VERDICT: ship
