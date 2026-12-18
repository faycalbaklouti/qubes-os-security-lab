BLOCKING: none

NON-BLOCKING:
- Smallest fix | Publish drop-all rules for each address a qube leaves unused after shutdown or a successful netvm change. The diff does that, with the exceptions below.
- State ownership | `NetVMMixin` owns the transition. In `qubes/vm/mix/net.py`, `_address()` reads one family at 69–75; shutdown collects both at 337; pre-set saves them at 666–674; set consumes them at 699–701. `block_in_netvm()` handles connection and write errors at 513–529. `reload_firewall_for_vm()` remains the sole writer at 531–568 and checks shared addresses at 550–557.
- Existing helpers | Searched the checkout for firewall writers, address getters, connected-qube enumeration, netvm event producers and QubesDB fixtures. The patch reuses `connected_vms` at `qubes/vm/mix/net.py:268`, `get_vms_connected_to()` at `qubes/app.py:885`, and the empty firewall's existing drop policy and serializer at `qubes/firewall.py:445–458,562–579`. The tests reuse `setup_netvms()` and `TestQubesDB`.
- Removals | None. The disconnected QubesDB case at `qubes/tests/vm/mix/net.py:531–536` looks like guard coverage, but removing the connection check would let shutdown call `rm()` on `None`. The loop test at 404–412 checks that loading completes and breaks the loop. Neither merely exercises a guard.
- Beyond the bug | `qubes/vm/mix/net.py:541–547` now reads both addresses and loads `vm.firewall` before removing any entries on ordinary reloads. Previously it read each address separately and loaded the firewall after removal. This changes failure ordering, but I found no regression for a valid connected qube. The optional parameter preserves existing callers. No existing tests, property defaults or firewall policy operators changed.

CHOICE: n/a

VERDICT: ship
