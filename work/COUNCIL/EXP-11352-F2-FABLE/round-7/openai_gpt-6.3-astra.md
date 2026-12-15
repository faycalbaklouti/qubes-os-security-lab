BLOCKING:
- `qubes/vm/mix/net.py:651` | The paused path blocks the current net qube even when the assignment changes nothing. The existing `test_146_netvm_defer` exercises `vm.netvm = vm.netvm` at `qubes/tests/vm/mix/net.py:185`. The ordinary path already excludes this case at lines 663–664. | Restrict the paused call to actual changes using the same comparison. Keep deferred bookkeeping intact.
- `qubes/tests/vm/mix/net.py:466–468` | `setup_netvms()` already creates and registers `self.nonetvm` at lines 61–67. It inherits the same default net qube. Creating a fifth qube and inserting it directly into `_dict` duplicates the fixture. | Use `other = self.nonetvm` after `setup_netvms(vm)`. Keep the shared-address assertion.

NON-BLOCKING:
- Smallest fix | Publish drop-only rules for each address the departing qube leaves unused in its old net qube. The production diff does that except for the unchanged paused assignment above.
- State ownership | `NetVMMixin.reload_firewall_for_vm()` at `qubes/vm/mix/net.py:520–553` owns publication. Lines 529–540 select and filter addresses, 546–549 select the rules, and 550–553 publish and signal. `block_in_netvm()` at 503–518 owns cleanup error handling. Lines 327, 651 and 663–664 trigger cleanup. There is no second writer or scheduler.
- Existing helpers | I searched for `reload_firewall_for_vm`, `/qubes-firewall/`, `connected_vms`, address lookup helpers, `qdb_entries`, `untrusted_qdb` and `TestQubesDB`. `qubes/firewall.py:456–458,562–579` defines the drop policy and serialization. `qubes/vm/qubesvm.py:1203–1213` returns `None` on connection failure. Keep the separate check for that result and the handler for write errors.
- Tests | `qubes/tests/vm/mix/net.py:382–384` checks a guard through a mock rather than the published rules. Keep it because a later reload could mask an intervening drop. Lines 496–503 check that a refused connection does not abort shutdown. Keep both test methods and the detach-failure and shared-address cases.
- Scope | `attached=True` preserves existing callers. No existing operators, property defaults, firewall defaults or tests change. Disconnection now leaves a drop policy in QubesDB. The supplied live results still show 248 forbidden packets when the firewall service remained busy throughout departure and return. The commit describes that limitation.

CHOICE: n/a
VERDICT: shrink
