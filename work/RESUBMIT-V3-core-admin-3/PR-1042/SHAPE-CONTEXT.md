Context for the shape round on QubesOS/qubes-core-admin#1042, revision (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3, 17 Dec 2026).

Tree under review: c99659fdfbbbe644b0310bbbd680854e79c9cfce. Two commits on main fb2b66d8: the fix 370d5942 (`qubes/vm/mix/net.py` +58 -5) and the tests fe27dd89 (`qubes/tests/vm/mix/net.py`). Shape rounds 1 and 2 said shrink; every point was removed (the literal drop policy, the block_in_netvm mock, then the eager address and firewall lookups on the drop-all path). Their RESPONSES.md are in round-1 and round-2.

Why it changes: ben-grande on #1029 (r4959664519, 17 Dec): "pre_event handlers should really avoid writing things". #1042 wrote drop-all rules into the old net qube's QubesDB from property-pre-set:netvm, so a change refused after that write left the qube's traffic dropped there. Our draft PR "Detach the old net qube in property-set:netvm" moves the detach the same way and conflicts with #1042 in this file.

Owner and shape:
- NetVMMixin owns the qube's network lifecycle. The net qube's reload_firewall_for_vm() stays the one writer of a qube's firewall entries, both families. Its drop-all mode now takes the addresses (blocked_addresses=) instead of attached=False and serializes an empty Firewall(vm, load=False).
- The qube's default addresses depend on its netvm, so they are read in property-pre-set:netvm (self._netvm_left = (old netvm, (ip, ip6)), only when the old net qube is running and the netvm changes) and written in property-set:netvm (consumed once). Reading them in the set handler loses them when the netvm becomes None or the new net qube has no IPv6. That was tested and rejected.
- Shutdown passes (self.ip, self.ip6) for the current netvm.
- Conditions found by the patch rounds: no snapshot through a netvm loop being repaired on load (test_148). The qube's own running state is not part of the condition, so a change while it stops is covered (test_181 sub-test).

Patch rounds 1-3 (GPT 6.3 Astra): rounds 1 and 2 blocked on the load loop and the stopping window, both fixed with regression tests; round 3 clean.

style-check --kind shape: 0 failures, WARN size (64 changed non-test lines): the snapshot and its comment, the address parameter of the writer, the shared-address check, the error path, three call sites and the docstrings. Removing the snapshot reopens the IPv6 and removed-netvm cases, and removing the shared-address check cuts a running qube's rules (manually set IPs).

Unit arms (run-tests qubes/tests/vm/mix/net.py, CI container) on tree c99659fd: final 16 passed, 1 skipped. PR head code: 2 failed (refusal, stopping qube). main: 2 failed. Naive move: 2 failed. Round 1 code: 2 failed (load loop, stopping qube). Round 2 code: 1 failed (stopping qube).
