# Responses to plan round 1 (critic openai/gpt-6.3-astra), by Claude Opus 5.5

## BLOCKING

1. Option A leaves a refused change able to cut a running qube off. **Fixed in the owner: option B taken.** `on_property_pre_set_netvm()` now only reads. It keeps `(self.netvm, (self.ip, self.ip6))` in `self._netvm_left` when the netvm changes, and `on_property_set_netvm()` writes the drop-all rules from that snapshot. A refused change (any raise after the snapshot, `detach_network()` included) never reaches the set handler, so nothing is written. The existing sub-test "detach fails, rules stay" covers that and passes on the new tree (15 passed).
2. "has to stay before the change" mixed reading with writing. **Fixed.** The text now follows the final code: qubesd reads the old addresses before the change and writes the rules after it. The prose writer gets this as a fact, with the link to `_default_ip()`/`_default_ip6()`.
3. The combined tree with the move PR isn't defined. **Partly fixed, partly rejected.**
   - Fixed: the order on the combined tree is now simple and stated in FACTS.md. The pre-event keeps only the read (the snapshot), and the write comes at the start of the set handler. After the move PR lands, it goes right after its `detach_network()` call, so a failed detach leaves the rules (as "detach fails, rules stay" asserts today).
   - Tested on the new tree: refusal (the detach-failure sub-test), a successful change, removing the netvm (new sub-test "removing netvm"), losing IPv6 ("changing netvm": netvm1 has IPv6, netvm2 doesn't), the deferred change ("changing netvm while paused" with `apply_deferred_netvm()`), and the shared address (`test_181`).
   - Fixed: a fresh end-to-end run with the installed package, stock, then patched, then stock again, since the implementation changes.
   - Rejected: building and testing the combined tree in this PR. The move PR is a draft in another lane, whose detach-failure handling is still an open question to ben (its body asks him). The rebase of whichever PR is merged second defines the merged code, and that rebase gets its own shape review.
4. Environment in the disclosure sentence. **Fixed.** The sentence says what the AI did and that nothing was checked by hand. The environment stays in the Testing and verification fold.

## NON-BLOCKING

- B as "duplication". **Fixed in the plan.** B adds transient state, not a second address computation. The snapshot is an instance attribute (`self._netvm_left`, set to `None` in `__init__`), not a persistent feature. Lifetime: every `property-set:netvm` is fired after a `property-pre-set:netvm` in the same synchronous call (`property.__set__`, `on_property_reset_netvm` after `on_property_pre_reset_netvm`, `apply_deferred_netvm`, `Qubes.on_property_set_default_netvm` after its pre-set loop). Each pre-set assigns the snapshot again (`None` when the netvm doesn't change), and the set handler clears it before writing. So a refused change can't leave a snapshot for a later set.
- Reject C. **Agreed**, rejected for the same reason.
- "reopens the leak" overstated. **Fixed**: "the moved variant leaves the old accept entries in QubesDB" (unit fixture). The installed-package proof is separate.
- "no other qube can attach" overstated. **Fixed**: "the property setter doesn't yield between the two events".
- Process details led the text. **Partly taken.** The behaviour comes first. The move PR and the rebase offer stay as one sentence in the body: the orchestrator's decision and qubes-maintainer-review rule 3 require the overlap and the rebase offer in the body, and the move PR's judge held that PR for the missing cross-reference. The `Related to` line stays for QubesOS/qubes-issues#6733.
- Attribution to Marek and ben. **Fixed in the plan**: ben's request is cited (#1029 r4959664519), and the choice of B is my judgement.
- Regenerate the body. **Taken.** The code changes, so prose_writer.py writes the body from the new FACTS.md and the final diff, then one cut-only prose round.
- One prose round can't cover a revised implementation. **Taken.** A patch round and the shape round on the exact tree come before the prose round, and the tests stay in their own commit.
