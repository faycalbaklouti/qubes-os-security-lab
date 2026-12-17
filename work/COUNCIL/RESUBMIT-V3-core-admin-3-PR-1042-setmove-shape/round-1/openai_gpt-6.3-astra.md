BLOCKING:
- `qubes/vm/mix/net.py:547-550` | The literal `{"policy": "drop"}` duplicates the serialization of an empty firewall. `qubes/firewall.py:446-458,562-579` already provides an empty rule list with `load=False`, its drop policy and its QubesDB serialization. | Select the empty firewall for departed addresses and keep one call to `qdb_entries()` for both cases.
- `qubes/tests/vm/mix/net.py:407-409` | Mocking `block_in_netvm` during deferred application prevents the test from observing what the real handler writes. `assert_not_called()` tests the implementation guard. | Call `apply_deferred_netvm()` without that mock and retain the QubesDB assertions at lines 406 and 410.

NON-BLOCKING:
- Smallest fix | Replace stale rules for unshared addresses on shutdown or a successful netvm change, using the old addresses captured before the change. The production diff stays within that scope apart from the duplicated serialization.
- State ownership | `NetVMMixin` initializes the snapshot at `qubes/vm/mix/net.py:286`, captures it at 651-657 and consumes it at 682-684. Shutdown supplies current addresses at 328. Both paths use `block_in_netvm` at 504-518. `reload_firewall_for_vm` owns address selection, shared-address filtering and publication at 527-554. Keep these lifecycle paths.
- Existing helpers and fixtures | I searched for `reload_firewall_for_vm`, netvm property events, `connected_vms`, `qdb_entries`, `Action.drop`, `untrusted_qdb`, `setup_netvms` and `TestQubesDB`. Keep the existing writer, connected-qube generator and test fixtures. The QubesDB availability check is necessary because `qubes/vm/qubesvm.py:1205-1213` can return `None`.
- Remaining tests | Keep the refusal, detach failure, address reuse, shutdown, stopping-window and QubesDB failure cases. Keep `test_148_netvm_load_loop`: it checks that loading a saved loop actually breaks the connection without following the loop.
- Scope | No existing tests, public defaults or firewall rule operators change. Ordinary reloads still select both address families. The new optional argument changes the internal writer interface. Publication remains asynchronous from the firewall agent's perspective, so the patch does not eliminate the interval before the agent processes the update.

CHOICE: n/a
VERDICT: shrink
