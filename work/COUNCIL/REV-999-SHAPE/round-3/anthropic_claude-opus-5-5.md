1. The smallest fix is to start the expiry timer that `save()` already arms whenever rules enter memory without going through `save()`. That happens in `load()`, which runs after a qubesd restart once the `domain-load` handler forces the lazy property, and in `clone()` for disposables. The diff does that. Three additions are tied to the fix:
   - The timer callback no longer reloads the file (`firewall.py:512-519`). Reloading would replace a disposable's cloned rules with the default accept rule.
   - The callback returns early for a removed qube (`:515`). Disposables now get timers and are usually removed before their rule expires.
   - The handler catches load errors (`net.py:788`), so loading every firewall at start can't stop qubesd.

   Marek asked for both design points in his review: removing expired rules from `self.rules` (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763) and "simply always load firewall on domain load" (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983).

2. `qubes.firewall.Firewall` owns the state.
   - Expired rules are dropped in one place, `save()` at `firewall.py:528-536`.
   - The earliest expiry is computed and the timer armed in one place, `_schedule_expire_rules()` at `:555-569`. It is called from `clone()` `:483`, `load()` `:503` and `save()` `:553`.
   - `firewall-changed` is fired in one place, `:552`.
   - The only other expiry filter is main's own one in `qdb_entries()`, which stays.
   - The diff calls the expiry check, the event and `call_later` once each.

3. These existing pieces are reused:
   - `Expire.expired` (`firewall.py:244`, untouched).
   - Main's `call_later` block, moved as is.
   - The `self not in self.app.domains` check, as in `qubesvm.py:1551` and `dispvm.py:1157`. `VMCollection.__contains__` (`app.py:871`) accepts the qube object.
   - The lazy `NetVMMixin.firewall` property.
   - In the tests, the `TestVM`/`TestApp`/`TestVMM` fixtures and `TC_10_Firewall` setUp/tearDown, which delete `/tmp/test-firewall.xml`.

   What I searched: `domain-load` handlers (`net.py:288` checks netvm loops and returns early without a netvm, so it can't host this without restructuring), `firewall-changed`, `.rules` users (`admin.py:2347`, `:2374`), the `firewall.clone` call site (`dispvm.py:441`), `__contains__`, and the `with (` multi-context form in tests (already used at `tests/vm/mix/net.py:129`).

4. No hunk can go without bringing the bug back or turning on a regression the fix itself causes.
   - `test_010_auto_expire_removed_vm` (`tests/firewall.py:667-675`) tests the guard through the private callback. It is the only test that fails without that guard, and it asserts two visible effects: no event and no file.
   - In `test_190` (`tests/vm/mix/net.py:410-427`), only the handler's `except` path is tested. Its last assertion (`:427`) also passes on main.
   - Nothing tests the handler's working path, where a valid file with an expiring rule gets a timer through `domain-load`. A removal-only review can't fix that gap.
   - `fw.rules = list(rules)` (`:593`) stays. Without it, the test's own `rules.pop(2)` would compare a list with itself if `save()` ever stopped rebinding `self.rules`. That point corrects my round-2 note.

5. Operators, defaults and the API are unchanged; `Expire.expired` still uses `<`. Behaviour that changes:
   - `admin.vm.firewall.Get` stops returning a rule once it expires, because `save()` now rebinds `self.rules`.
   - Every `firewall.xml` is parsed when `qubes.xml` loads, including offline loads.
   - A broken `firewall.xml` now logs a warning at each start.
   - The timer no longer picks up a `firewall.xml` edited by hand.
   - A disposable gets a `firewall.xml` when its first rule expires.
   - Existing test `test_006` now runs with the timer and real timestamps. Its 3 s + 3 s sleeps leave about 1 s of margin.
   - `TestVM` gains `app.domains`.

   I ran `qubes/tests/firewall.py` on tree `66e8a93b`: 56 passed, 2 xfailed. I couldn't run `qubes/tests/vm/mix/net.py` on this host: every test there fails with the same `TypeError` (from `tests/vm/qubesvm.py:323`), so `test_190` is unverified here.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/vm/mix/net.py:425-427`, the last assertion (`vm.firewall.qdb_entries()` raises) | It tests main's existing fail-closed lazy property, not this change. Keep it only because NOTES shows it is the one assertion that catches a fallback to default rules. If a reviewer calls it noise, delete those three lines.
- `firewall.py:503` with `:553` | A qube loaded at start and later edited through `admin.vm.firewall.Set` ends up with two pending timers for the same expiry. The second firing causes one extra `save()` and one extra QubesDB rewrite. Main already did this on repeated saves. No change; mention it if asked.
- `qubes/vm/mix/net.py:782-791` runs in offline loads too | It only parses the file and warns, so it's harmless. An offline check would be new code. No change.
- `qubes/tests/firewall.py:578-602` (`test_006`) | It depends on wall-clock sleeps with about 1 s of margin. Time is the behaviour under test and main already slept. Keep it, and watch for flakes on a loaded CI.

CHOICE: n/a

VERDICT: ship
