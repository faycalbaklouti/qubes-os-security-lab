1. The smallest fix is to call the existing `Firewall.save()` on resume for each qube that has `expire=` rules. That drops the rules that expired during sleep, rewrites the net qube's QubesDB through `firewall-changed`, and starts the timer again. The diff does only that: one step in `suspend_post()`, one fixture line and one test.

2. `qubes.firewall.Firewall` owns the state, through `save()`, `_expire_rules()`, `qdb_entries()` and its `loop.call_later` timer. The diff computes, filters or schedules it in these places:
   - `qubes/api/internal.py:416`: `any(rule.expire for rule in vm.firewall.rules)` picks the qubes to save. It reads `rule.expire` the same way `save()` already does at `qubes/firewall.py:526`.
   - `qubes/api/internal.py:417`: `vm.firewall.save()` does the filtering (`firewall.py:527`, and `qdb_entries` at :573) and the scheduling (`firewall.py:554-560`). The hook itself does none of this.
   - `qubes/api/internal.py:410-414`: the domain walk with the AdminVM and LocalVM filters. It is the fifth copy in this file, after the four loops in `suspend_pre()` and `suspend_post()`. The LocalVM filter matches maintainer-merged `ec5e1b24` "Skip RemoteVM when suspending the system". `AdminVM` is a subclass of `LocalVM` (`qubes/vm/adminvm.py:67`) and has no `firewall`, so both filter lines are needed.

3. I grepped `expire`, `call_later`, `_expire_rules`, `def save` and `def load` in `qubes/firewall.py`, `firewall` in `qubes/vm/mix/net.py`, and `expire|suspend|resume|wake` in `qubes/ext/`.
   - `Firewall._expire_rules()` (`firewall.py:510`) does `load()` and then `save()`. It is private and the extra `load()` isn't needed here, so calling the public `save()` is right.
   - `NetVMMixin.on_firewall_changed` (`net.py:758`) and `reload_firewall_for_vm` (`net.py:502`) are reached through `save()`.
   - In `qubes/tests/api_internal.py`, the fixture `create_mockvm()` and the `PREVIOUSLY_PAUSED` patch come from `test_001`.
   - No extension handles suspend or resume, and nothing else re-arms expiry.

4. I would delete nothing that matters.
   - The `any(...)` filter is not a micro-optimisation in the sense of #999. Without it, every resume would rewrite or create `firewall.xml` for every qube and reload every net qube's QubesDB.
   - The broad `except` is backed by a live reproduction: a truncated `firewall.xml` in a halted qube would otherwise keep every qube paused. `suspend_post`'s sibling `suspend_pre()` uses the same broad `except` for a failing qube.
   - The fixture line `firewall=mock.Mock(rules=[])` is needed. `spec=LocalVM` has no `firewall`, so without it the new test can't configure rules, and the existing tests would go through the warning path.
   - In the test, `plain_vm.firewall.save.assert_not_called()` checks the filter, but that filter has its own visible effect (files are not rewritten), so it stays.
   - Some test lines can go without losing any assertion: `features={"qrexec": True}` at lines 223 and 228, and `plain_vm.is_running` and `get_power_state` at lines 229-230.

5. Beyond the bug, nothing changes in operators, defaults or the API, and no existing test changes apart from the one added fixture attribute. Each resume now does three new things for qubes with any `expire=` rule:
   - Rewrites their `firewall.xml`.
   - Fires `firewall-changed`.
   - Adds one more timer. The old handle is never cancelled, so it later runs a redundant `load()`+`save()`. Every admin-API `save()` already behaves this way.

   A new warning can also appear in the log.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/api_internal.py:226`: `mock.Mock()` gets a truthy `expire` only from Mock's automatic attributes, so the test case hides its intent | `mock.Mock(expire=mock.Mock())`
- `qubes/tests/api_internal.py:223,228-230`: `features={"qrexec": True}` and `plain_vm`'s `is_running`/`get_power_state` setup were copied from `test_001`, and no assertion here depends on them | delete those lines and keep `expiring_vm.get_power_state.return_value = "Paused"`, which the order assertion needs
- `qubes/api/internal.py:417` / `qubes/firewall.py:560`: the stale `call_later` handle survives resume and fires a duplicate `_expire_rules()` later. It is harmless and already happens on every `save()` | no change here; leave it to the timer rework in #999

CHOICE: n/a

VERDICT: ship
