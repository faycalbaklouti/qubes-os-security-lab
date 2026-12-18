BLOCKING:
- `qubes/tests/vm/mix/net.py:366` | `test_148` already covers an unrelated cycle. In `test_149`, `vm -> netvm1 -> netvm2` suffices to reject `netvm2 -> vm`. The extra edge makes the network cyclic before the setter runs. | Delete that line. Keep the setter rejection and the load check under the iteration guard.

NON-BLOCKING:
- The smallest fix is to walk the proposed netvm chain instead of collecting every downstream qube. | The production diff does only that.
- `NetVMMixin` owns `netvm`. `is_connected_to()` computes reachability at `qubes/vm/mix/net.py:69-82`. | Keep its callers at `qubes/vm/mix/net.py:97,316` and `qubes/app.py:1004`. The default setter still filters qubes that inherit the default.
- Searched for `connected_vms`, `get_vms_connected_to`, `is_connected_to`, `displays_itself`, netvm walks and loop tests. | Keep the new helper. `qubes/app.py:886` computes the full downstream set. `qubes/ext/gui.py:50` treats any repeated node as a loop, which would disconnect an unaffected qube here.
- `test_149` guards against collection iteration, the measured regression. The direct setter call avoids the separate UUID lookup that iterates at `qubes/app.py:848-855`. | Keep the guard and the existing `get_vm()` and `setup_netvms()` fixtures. The other new tests exercise rejection, recovery and preservation of valid connections.
- `qubes/app.py:1004` replaces `==` with an identity check inside the helper. `VMProperty` resolves references through the domain collection, and the VM classes define no custom equality. | No observable change to defaults, errors, public collection behaviour or existing tests.

CHOICE: n/a

VERDICT: shrink
