# Responses to patch round 2 (critic openai/gpt-6.3-astra), by Claude Opus 5.5

## BLOCKING

1. A netvm change while the qube is stopping (`_is_running` already cleared, `domain-shutdown` not fired yet) skips the snapshot. Then the shutdown handler reads the new netvm and the old accept rules stay. **Reproduced in the fixture and fixed in the owner, with a smaller condition rather than a new handler.** The window opens in `on_libvirt_domain_stopped()` and runs through `cancel_start()`, `save_mem()`, the Halting wait and `storage.stop()`. A synchronous `domain-stopped` handler would shrink the window without closing it. So the snapshot no longer requires the qube to be running. It requires the old net qube to be running, because only then can `reload_firewall_for_vm()` write. Whenever the netvm changes away from a running net qube, the drop-all rules go there on `property-set:netvm`, whatever the qube's own state. The later `domain-shutdown` writes into the new net qube, or does nothing without one. The PR head had the same gap: its pre-set handler returned before `block_in_netvm()` for a qube that wasn't running.
   - The load-loop case stays safe. A qube on a loop can't be running (the setter refuses loops, and a qube can't start through a loop of net qubes), so `self.netvm.is_running()` is false and short-circuits before any address is read. `test_148` still passes and still fails on round 1's code.
   - A halted qube moved off a running net qube gets drop-all rules written there again. That is harmless: they are the rules its shutdown wrote, or stale rules from before the fix was installed. A running qube sharing the address keeps its rules.
   - New sub-test in `test_181`, "netvm changed before the shutdown events": with the qube not running and its rules published in a running netvm1, `vm.netvm = None` leaves drop-all rules there.

   Results (`run-tests qubes/tests/vm/mix/net.py`, CI container): tree 17a0f1d4 16 passed. Round 2's code (563e919a) fails `test_181`, the new sub-test. PR head code: fails `test_147` (refusal) and `test_181` (new sub-test). main: 2 failed. Round 1's code: fails `test_148` and `test_181`.

## NON-BLOCKING

- The running checks repeated for the snapshot and the detach. **Resolved by the fix**: the snapshot condition now differs from the detach condition (`self.netvm.is_running()` only), so no common check is left to share.
- Compare only the matching family. **Not taken** (as in round 1): the line is unchanged from the reviewed PR head, and it is bounded.
- Comment wording. **Taken**: "save them before it changes, and publish the drop-all rules on property-set:netvm only if the change succeeds."
- "leaves both net qubes as they were". **Taken**: "leaves both firewall rule sets unchanged".
- "as two qubes with a manually set IP can". **Taken**: "Keep the rules if another running qube on the same net qube uses that address."
- Tests message. **Taken**: "Check that qubesd logs a failed write. Loading a saved netvm loop must still break the loop without looking up the IPv6 address." It also names the new stopped-qube case.
- Both event paths and the shared writer. **Recorded** in FACTS.md and the shape context. Live checks follow the shape round.
