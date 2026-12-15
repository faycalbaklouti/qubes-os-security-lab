BLOCKING: none

NON-BLOCKING:
- Smallest fix | Refuse an effective netvm change before detaching any affected qube while a running HVM's stubdomain retains a vif. The diff does only that, consistent with the [requested temporary refusal](https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171).
- State ownership | `NetVMMixin.check_emulated_nic_netvm_change()` owns the predicate at `qubes/vm/mix/net.py:596-616`. The direct handler calls it at `:622`. `qubes/app.py:2045-2049` selects default users once, `:2051-2052` checks them before any detach, and `:2053-2063` dispatches the existing events. Successful default changes evaluate the predicate twice. Keep both calls: removing the first pass caused two unwanted detaches in the recorded mutation test.
- Existing helpers | I searched for `stubdom_xid`, `/device/vif`, netvm pre-set and pre-reset handlers, and default-netvm fixtures. `qubes/vm/qubesvm.py:1129-1152` already resolves and caches the stubdomain ID. No existing helper checks its vif directory. The tests reuse `setup_netvms()` at `qubes/tests/vm/mix/net.py:42` and `TC_90_Qubes.setUp()` at `qubes/tests/app.py:651`.
- Deletions | None. `qubes/tests/vm/mix/net.py:332-364` checks refusal, unchanged state, same-value assignment, halted changes and switching after unplug. `qubes/tests/app.py:1507-1538` checks that rejected default assignments and resets leave other qubes attached. Neither test merely exercises a guard.
- Scope | No existing operators, defaults or tests change. The refusal also precedes the stopped-provider check and paused-qube deferral at `qubes/vm/mix/net.py:622-642` for affected qubes. The supplied live evidence covers Linux HVMs on Qubes 4.3.2, not Windows or MiniOS. Keep the issue reference without `Fixes`: the underlying toolstack still cannot move the stubdomain's interface.

CHOICE: n/a
VERDICT: ship
