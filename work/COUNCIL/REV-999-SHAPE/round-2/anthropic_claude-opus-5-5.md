1. **Smallest change.** Start the expiry timer whenever rules enter `Firewall` memory, which means in `load()` and `clone()` as well as `save()`, and load each qube's firewall on `domain-load` so the timer exists after a qubesd restart. The diff does that, plus three changes the fix forces:
   - It drops `self.load()` from `_expire_rules()`. Since `load()` now schedules too, keeping the reload would add a second timer on every expiry, and it would replace a disposable's cloned rules with the default "accept" rule.
   - `save()` now removes expired rules from `self.rules`. Without that, the `min()` would keep re-arming a timer with a negative delay for the expired rule.
   - It adds a check for a removed qube. Disposables now have timers and are usually removed before their rules expire.

   Nothing outside the bug's path is changed.

2. **Owner of the state.** `qubes.firewall.Firewall` owns `self.rules` and their expiry. In the final tree:
   - **Expiry filter:** `qubes/firewall.py:530` in `save()`, using `rule.expire.expired`. The only other filter is `qdb_entries()` at `:582`, which is unchanged main code.
   - **Rule list rewritten:** `:528`, `:536`.
   - **Earliest expiry:** computed once, in the `min()` at `:559-562`.
   - **Scheduling:** done once, `:563-569`, which is main's block moved. It's called from `clone()` `:483`, `load()` `:503` and `save()` `:553`.
   - **Timer callback:** `_expire_rules()` `:512-519` returns early for a removed qube (`:515`), otherwise calls `save()`.
   - **Loading at start:** `qubes/vm/mix/net.py:782-791`, `on_domain_load_firewall`.

   No second pass drops rules, fires `firewall-changed` or arms a timer. `save()` does read the list twice (its loop, then the `min()`). Merging the two would need the earliest expiry computed in two places again.

3. **Existing helpers already used.**
   - `Firewall.save()` already drops expired rules, fires the event and re-arms. The callback reuses it.
   - `Expire.expired` (`firewall.py:244`) is untouched and reused at `:530`.
   - The `if self not in self.app.domains` check matches `qubesvm.py:1551` and `dispvm.py:1157`.
   - The lazy `firewall` property (`net.py:777`) is reused by the handler.
   - The tests use the `TestVM`, `TestApp` and `TestVMM` fixtures already in `tests/firewall.py`, plus `qubes.tests.vm.TestApp`.
   - The `tempfile` plus `patch("qubes.config.qubes_base_dir", tmpdir)` setup matches `tests/vm/qubesvm.py:3434`.
   - The broad-`except` precedent is `app.py:1915` and `qubesvm.py:1885`.

   What I searched: `except Exception`, `offline_mode`, `domain-load` handlers (`net.py:288` has an unrelated loop check), `not in .*app.domains`, `qubes_base_dir` in the tests, `call_later`/`call_at`, and the `firewall.clone` call site (`dispvm.py:441`).

4. **What I would delete.** No hunk can go without bringing the bug back or breaking something. Two tests exercise a guard rather than the expiry itself:
   - `test_010_auto_expire_removed_vm` (`tests/firewall.py:667-675`) checks the removed-qube guard through the private callback. It's the only test that fails without that guard, so it stays.
   - In `test_190_domain_load_firewall_broken` (`tests/vm/mix/net.py:410-427`), the `assertLogs` part checks the handler's `except`. The last two lines (`:425-427`) check the lazy property's existing fail-closed behaviour, and NOTES says they also pass on main. NOTES also shows they are the only assertion that fails if someone later makes a broken file fall back to the default rules, so I keep them.

   One token is redundant: `fw.rules = list(rules)` at `tests/firewall.py:593`. `save()` now binds `self.rules` to a new list, so main's `fw.rules = rules` already works.

5. **Changes beyond the bug.** No operators change (`Expire.expired` still uses `<`), no defaults and no API. Visible changes:
   - Every `firewall.xml` is read when qubes.xml loads, including offline loads (backup restore at `backup.py:845`, the test apps). A broken file now logs a warning at each start.
   - The timer no longer picks up a `firewall.xml` edited by hand.
   - A disposable gets a `firewall.xml` the first time one of its rules expires. This overlaps qubes-issues#11318 and PR #1000.
   - An already-expired rule passed to `admin.vm.firewall.Set` is removed from memory right away, not when the timer fires.
   - `test_006` now runs with the timer active and uses a real UNIX timestamp, so its existing 3 s + 3 s sleeps now matter, with about 1 s of margin on each side.
   - `TestVM` gains `app.domains`.

   Marek asked for both of the main design points in his #999 review:
   - removing expired rules from `self.rules` without copying `save()`: https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763
   - "simply always load firewall on domain load": https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/firewall.py:593` `fw.rules = list(rules)` | Redundant now that `save()` rebinds `self.rules`. Revert to main's `fw.rules = rules` to shrink the diff by one line.
- Commit body, 12 lines | The repo's p90 is 9 lines (qubes-core-admin.md §5). The last sentence ("test_006_auto_expire_rules never ran its timer ...; now it does.") can go. That note belongs in the PR text.
- `qubes/vm/mix/net.py:782-791` runs in offline apps too (backup restore, `backup.py:845`) | It's harmless because of the `except`, and adding an offline check would be new code. Say it in the PR if a reviewer asks; no change.
- `tests/firewall.py:578-602` (`test_006`) depends on wall-clock sleeps with about 1 s of margin | The sleeps were already on main, and timing is the behaviour under test. Keep it, and watch for flakes on loaded CI.

CHOICE: n/a

VERDICT: ship
