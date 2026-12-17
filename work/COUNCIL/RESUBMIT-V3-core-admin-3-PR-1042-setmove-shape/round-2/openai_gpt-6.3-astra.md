BLOCKING:
- `qubes/vm/mix/net.py:530–534` | The blocking path reads both current addresses and `vm.firewall`, then discards all three. The firewall getter at lines 829–832 can load `firewall.xml` and raise before the drop rules are written (`qubes/firewall.py:484–501`). A stopped qube changing its net qube now depends on its saved rules being readable. | Remove the eager lookups from the blocking path. Keep the saved addresses, empty firewall and shared writer.

NON-BLOCKING:
- Smallest fix | Publish drop rules for unused addresses on shutdown or after a successful net qube change, saving the old addresses before the change. The eager lookups are the only excess I found.
- State ownership | `NetVMMixin` initializes the snapshot at `qubes/vm/mix/net.py:286`, replaces it at 653–659 and consumes it at 684–686. Shutdown supplies current addresses at 328. Both paths use `block_in_netvm()` at 504–518. `reload_firewall_for_vm()` selects the rules at 530–534, filters addresses at 535–545 and writes them at 546–556. No second writer or scheduler is needed.
- Existing helpers | I searched for `reload_firewall_for_vm`, `/qubes-firewall/`, `connected_vms`, `untrusted_qdb`, `qdb_entries` and the netvm property handlers. Keep `Firewall(load=False)`, `Firewall.qdb_entries()`, `setup_netvms()` and `TestQubesDB`.
- Tests | Keep all three tests. The disconnected case at `qubes/tests/vm/mix/net.py:541–548` exercises a guard, but removing that guard would let shutdown dereference `None`. The loop test at 410–421 checks that loading repairs the connection without following the loop.
- Scope | The optional `blocked_addresses` argument defaults to `None`. No existing operator, firewall policy, property default or existing test changes. The new failure dependency above goes beyond the reported bug.

CHOICE: n/a

VERDICT: shrink
