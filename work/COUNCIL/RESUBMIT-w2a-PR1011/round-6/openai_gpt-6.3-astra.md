BLOCKING:
- `qubes/tests/vm/mix/net.py:412-416` | `setup_netvms()` already creates, registers and closes `self.nonetvm` at lines 61-73. Despite its name, that qube inherits `self.app.default_netvm` through `qubes/vm/mix/net.py:147-151`. It can serve as the conflicting peer. | Replace the five lines with `other = self.nonetvm`. Keep all six event calls.

NON-BLOCKING:
- Smallest fix | Refuse the second start before it replaces a non-halted peer's firewall rules on the same net qube. The production diff does only that.
- State ownership | `NetVMMixin.reload_firewall_for_vm()` owns the per-address rules at `qubes/vm/mix/net.py:502-521`. `on_pre_spawn()` invokes it at line 796. The new handler checks for a net qube at lines 772-773, collects addresses at 774, selects peers at 775 and checks identity, address overlap and power state at 779-781. No second conflict check or scheduling path exists.
- Existing helpers | Searched `qubes/` for address comparisons, duplicate-address helpers and address sets, and `qubes/tests/vm/` for peer fixtures. Keep `connected_vms` at `qubes/vm/mix/net.py:259-265`, `is_halted()` at `qubes/vm/qubesvm.py:3057-3063`, `get_vm()` and `setup_netvms()`. No existing helper performs the whole check.
- Test scope | Keep the IPv4 and IPv6 refusals, distinct addresses, halted peer, different net qube and no upstream net qube. The last call exercises the early return but also catches a startup regression for a qube with `netvm=None`.
- Public behavior | The refusal covers all non-halted peers, including paused or halting qubes, and disposables sharing an inherited address. Halted duplicates and clone semantics remain intact, consistent with [marmarek's comments on #11365](https://github.com/QubesOS/qubes-issues/issues/11365). Simultaneous starts and live property changes remain outside the fix. No existing operator, default or test changes.

CHOICE: n/a

VERDICT: shrink
