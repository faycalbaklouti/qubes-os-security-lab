# Responses to patch round 1 (critic openai/gpt-6.3-astra), by Claude Opus 5.5

## BLOCKING

1. Loading a saved netvm loop hangs qubesd, because the pre-set handler reads `self.ip6` through the loop. **Reproduced and fixed in the owner.** The snapshot is now taken only when `self.netvm is not None`, the netvm changes, the qube is running and its current net qube is running: the only case in which `reload_firewall_for_vm()` writes anything (it returns early for a halted net qube, and a halted qube's rules were already replaced on shutdown). The loop repair runs on `domain-load` for a qube that isn't running, so `self.is_running()` short-circuits before any address is read. New test `test_148_netvm_load_loop`: a self-connected provider without an `ipv6` feature, loaded through `_property_init()` as qubes.xml would load it. `features.check_with_netvm` is patched to raise, so a regression fails at once instead of hanging. The test then checks that `netvm` becomes `None`. Results (`run-tests qubes/tests/vm/mix/net.py`, CI container):
   - new tree b80cad1c: 16 passed
   - round 1's fix code (8bc20342) with these tests: `test_148` fails with `AssertionError: followed the netvm loop` (the reproduced hang, bounded)
   - main's code: `test_148` passes; 2 failed (`test_147`, `test_181`) as before
   - PR head code (d70f1eb0): 1 failed, the refusal sub-test of `test_147`

   A running qube can't be on a loop: the setter refuses loops while events are enabled, and a qube can't start through a loop of net qubes. A loop edited into qubes.xml for a qube that is still running is out of reach of this change, and main's detach path calls `is_running()` there as well.

## NON-BLOCKING

- The running decision split between the handlers. **Taken**: the snapshot producer decides, and the set handler only consumes (`if left is not None`).
- Compare only the matching family's address. **Not taken**: that line is unchanged from the PR head, which earlier rounds and its shape round reviewed. It runs on shutdown and netvm changes only, and loops were repaired at load, so the IPv6 lookup is bounded. Changing it widens the diff for no behaviour change.
- One writer, explicit drop, narrow exception. **Kept.**
- The refusal test retries the same transition. **Not taken, with the reason**: every public path fires `property-pre-set:netvm` before `property-set:netvm` in the same call, and each pre-set replaces the snapshot first. So a stale snapshot never reaches a set handler, and no test through the public API can tell the two apart. The sub-test claims only that a refused change keeps both net qubes' rules.
- `mock_block.assert_not_called()`. **Kept**: on a deferred apply, the old net qube (netvm2) already holds the drop-all rules, so a repeated drop write leaves QubesDB unchanged, and `TestQubesDB` doesn't record writes. The QubesDB state is asserted too.
- Live checks. **Taken**: the installed-package run (stock, patched, stock) follows the shape round.
- "a netvm" / "another netvm" in prose. **Taken** in the fix commit's message ("A net qube keeps ...", "moves to another net qube", "on that net qube"). `netvm` stays for the property and in the subjects.
- Repeated sentence. **Taken**: "This also affects a qube restarted with stricter rules."
- Mixed outcomes in the tests message. **Taken**: rewritten as separate sentences, which style-check passes with 0 warnings.
