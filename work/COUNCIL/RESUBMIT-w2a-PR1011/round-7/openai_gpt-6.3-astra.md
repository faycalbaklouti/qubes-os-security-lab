BLOCKING: none

NON-BLOCKING:
- Smallest fix | Refuse a start before firewall writes when another non-halted qube on the same net qube has either address. The diff does only that.
- State ownership | `NetVMMixin.reload_firewall_for_vm()` owns the per-address firewall entries (`qubes/vm/mix/net.py:502-521`). The only new check is `on_domain_pre_start_net()`: skip disconnected qubes at lines 772-773, collect assigned addresses at 774, filter peers at 775-779 and refuse at 781-784. No duplicate check or scheduling.
- Existing helpers | I searched `qubes/vm/`, `qubes/ext/` and `qubes/app.py` for connected-qube iteration, address conflicts, startup handlers and power-state predicates. Keep `connected_vms` at `qubes/vm/mix/net.py:259-265` and `is_halted()` at `qubes/vm/qubesvm.py:3057-3063`. `reload_connected_ips()` uses visible addresses and includes halted qubes, so it cannot replace this check. The test reuses `setup_netvms()` and `self.nonetvm` at `qubes/tests/vm/mix/net.py:42-81`.
- Removals | Delete nothing. Each event call at `qubes/tests/vm/mix/net.py:413-429` checks a distinct outcome. The last call protects startup without a net qube. The recorded mutation fails there when the early return is removed. No test merely exercises a guard.
- Scope | No existing operator, default or test changes. The refusal also covers disposables sharing an inherited address and peers in non-halted transitional states. Cloning, halted duplicates and separate net qubes remain supported. Simultaneous starts and changes to a running qube's network remain outside the guarantee. The earlier issue-thread claim about checking live network changes does not describe this tree.

CHOICE: n/a
VERDICT: ship
