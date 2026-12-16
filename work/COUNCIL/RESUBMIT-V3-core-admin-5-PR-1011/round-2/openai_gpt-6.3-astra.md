BLOCKING: none

NON-BLOCKING:
- Smallest fix | Refuse startup when another non-halted qube on the same net qube has either address. The diff does only that.
- State ownership | `NetVMMixin.reload_firewall_for_vm()` owns the per-address firewall entries (`qubes/vm/mix/net.py:502-521`). The sole new check skips disconnected qubes at lines 772-773, collects addresses at 774, filters peers at 775-780 and refuses startup at 781-784. No duplicate state or scheduling.
- Existing helpers | Searched for address comparisons, IP lookup helpers, `connected_vms` and `domain-pre-start` handlers. `connected_vms` (`qubes/vm/mix/net.py:259-265`) already selects direct peers. `QubesVM.is_halted()` (`qubes/vm/qubesvm.py:3057-3063`) supplies their state. The test reuses `get_vm()` and `setup_netvms()` (`qubes/tests/vm/mix/net.py:410-412`).
- Deletions | None. `qubes/tests/vm/mix/net.py:413-429` checks both address families and four allowed startup cases. Lines 428-429 reach the early return but also protect startup without a net qube. No test merely inspects a guard.
- Public behaviour | The check covers all non-halted peers, including paused disposables. A manually inherited address can prevent a second disposable or preload refill from starting. Concurrent starts can still pass, and changes to a running qube remain unchecked. No existing operators, defaults, allocation rules or tests change.

CHOICE: n/a
VERDICT: ship
