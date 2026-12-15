1. The smallest fix is to make `DispVM.is_preload_outdated()` report a firewall that differs from the disposable template's. `request_preload()` already discards an outdated preloaded disposable and moves on to the next one, or falls back to a normal disposable. The diff does only that, at `qubes/vm/dispvm.py:626-627`, plus one unit assertion block and one integration test. Neither test needs a new fixture.

2. `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py:600`) owns the state. The diff computes it in one place: `qubes/vm/dispvm.py:626-627`. The comparison isn't computed, filtered or scheduled anywhere else. The existing callers read it unchanged: `refresh_outdated_preload()` at `qubes/vm/mix/dvmtemplate.py:738` and `request_preload()` at `qubes/vm/mix/dvmtemplate.py:771`. The copy it compares against is made in one existing place, `self.firewall.clone(template.firewall)` at `qubes/vm/dispvm.py:441`. No handler or scheduling was added.

3. The diff already reuses these:
   - `Firewall.__eq__` (`qubes/firewall.py:460`), which compares the ordered rule lists.
   - `Firewall.load_defaults()` (`qubes/firewall.py:465`), which restores the rules in the unit test.
   - The existing `test_024_is_preload_outdated` fixture, with its volume `is_outdated` mocks.
   - `DispVMHelpersMixin.wait_preload`, `get_feat_preload` and `log_preload`, with the same set-up as `test_020` and `test_021`.

   I searched `qubes/` for `firewall != `, `firewall ==`, `firewall.clone`, `firewall.rules = `, `is_preload_outdated`, `def request_preload` and `def refresh_outdated_preload`. No second firewall comparison exists on `main` and none was added. `PRELOAD_OUTDATED_IGNORED_PROPERTIES` doesn't apply, because the firewall isn't a property.

4. I would delete nothing.
   - The unit block (`qubes/tests/vm/dispvm.py:1196-1200`) checks what the owner returns. It fails without the fix in both unit arms (`{} != {'firewall': ['rules']}`, on `main` and on the `release4.3` cherry-pick).
   - The integration test (`qubes/tests/integ/dispvm.py:1831-1852`) checks the real hand-out. It fails on the stock runtime twice (`'disp4368'` and `'disp8593' unexpectedly found`) and passes with the commit. `test_021` passes next to it.
   - `firewall.save()` at line 1845 isn't needed for the in-memory comparison. It keeps the test on the same path as `admin.vm.firewall.Set` (`qubes/api/admin.py:2374`, which sets the rules and then saves), so I would keep it.
   - The final `wait_preload` copies `test_021`.
   - No test exercises a guard instead of a behaviour.
   - The two `test-copy` warnings follow the file's pattern of one set-up per reason (`test_019` to `test_021`). Merging them would mean rewriting existing tests, so they don't justify a removal.

5. Nothing changes in operators, defaults, API or existing assertions; one block was inserted into `test_024`. Behaviour changes beyond the bug:
   - (a) Preloaded disposables whose firewall differs are now also removed by `refresh_outdated_preload()` when a property or volume event triggers it. That is the same discard path as today.
   - (b) After a qubesd restart, a preloaded disposable of a disposable template with custom rules compares as different, because the copied rules aren't saved (the open #1000). It is discarded on the next request, and that request gets a slower normal disposable. This fails safe, but the live case for it hasn't run yet.
   - (c) The outdated reason can now hold both `firewall` and `properties` keys. `request_preload()` joins them into its log line.

   The commit message should ship. `style-check --kind commit-msg` gives 0 failures and 0 warnings, with two low INFO notes. The bare `QubesOS/qubes-issues#11372` line is the form the repository guide (section 5) gives for an issue the commit doesn't close. The tags half of the issue stays open, so `Fixes` would be wrong. `style-check --kind shape` on tree e5f5982c9f76e4bcc771abc1b3c15f988cb38728 gives 0 failures and the two `test-copy` warnings discussed above.

BLOCKING: none

NON-BLOCKING:
- The qubesd restart case (5b) hasn't run in two arms yet | Run it before queueing, and state the result in the PR text: a preloaded disposable of a disposable template with custom rules is replaced once after a restart, and the request falls back to a normal disposable.
- `refresh_outdated_preload()` logs `reason="of outdated volume(s) or property(ies)"` (`qubes/vm/mix/dvmtemplate.py:743`), which now also covers firewall discards | Leave the line as it is in this PR, since changing it would grow the diff. If anything, add a tracker note.

CHOICE: n/a

VERDICT: ship
