BLOCKING: none

NON-BLOCKING:
- The first sentence of the commit body opens with its subordinate clause: "When a qube stops or its netvm changes, the old netvm keeps the firewall rules…" (S1, T1). | Put the main clause first: "A netvm keeps the firewall rules qubesd published for a qube's address after the qube stops or moves to another netvm."
- "until qubes-firewall has loaded its own rules" has an unclear antecedent. The nearest noun is qubes-firewall, but the meaning is the next qube (W7, the same class of point as round 4). | "until qubes-firewall has loaded that qube's rules."
- "Loading takes as long as the DNS lookups of its dsthost= rules, or as long as qubes-firewall is busy with other qubes" has three problems. "Loading" hides the actor (W2). "its" is ambiguous (W7). The second "as long as" can be read as "provided that". | "That can take as long as the DNS lookups for the qube's dsthost= rules, or longer while qubes-firewall handles other qubes."
- "Publish the drop-all rule set that qubesd writes for an empty rule list when the qube shuts down and when its netvm changes" lets "when…" attach to "writes" (S2, attachment ambiguity). | "When the qube shuts down or its netvm changes, publish the drop-all rule set that qubesd already writes for an empty rule list."
- "Keep the rules when another running qube has the same manually set address, and only log QubesDB errors, as the netvm may be shutting down at the same time" holds two propositions. The "as" reason seems to cover both (S6). | Split it: "Keep the rules when another running qube has the same manually set address. Only log QubesDB errors, as the netvm may be shutting down at the same time."
- "the old rules still apply until it loads the new ones": "it" could be the qube or qubes-firewall (W7). The sentence also opens with a conditional frame. | "The old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules."
- "released agents" is our shorthand, not a project term (W1). | "would make qubes-firewall in current templates report a parse error".
- The cross-family test `ip in (other.ip, other.ip6)` compares an IPv4 address with an IPv6 one on every pass. The loop already knows `addr_family`. | Optional, since the tree is already proven: `ip == (other.ip6 if addr_family == 6 else other.ip)`. That reuses the expression from the line above. Otherwise leave it as it is.
- The tests use two styles for the same mock:
  - `test_147` patches `QubesVM.is_running` with a lambda, `test_181` uses `patch.object(..., return_value=True)`.
  - `assertLogs` appears nowhere else in `qubes/tests` at fb2b66d8 (0 uses). The file mocks loggers with `patch.object`.
  | Use one `is_running` style across both tests. Or record in the lane note why the two differ. `assertLogs` is acceptable as is.
- The tests are 97 lines against 46 changed non-test lines. That is the 61-120 WARN band of `test-ratio` (C4.3). The sub-tests run in sequence on shared state, so one failure cascades into the later ones. | Add the one WARN sentence to the lane note: ten mutants, each caught by a sub-test. No code change.
- `block_in_netvm()` logs a warning for every client whose netvm stops at the same moment, for example at system shutdown. The existing detach loop in the same handler ignores the matching errors silently (`# ignore errors`). | Keep `warning`, which matches `qubesvm.py:1363` "Cannot watch QubesDB: %s". Say in the PR that the warning shows up when a client and its netvm stop together.
- The `try` also covers the `untrusted_qdb is not None` test, which cannot raise `qubesdb.Error` (`qubesvm.py:1208-1212`). | Fine on the tested tree. Narrow the `try` only if a maintainer asks.

Trade-offs, and the side maintainers would take:
- **Drop-all rules or removing the entries:** drop-all keeps an older agent in a template working with a new dom0, which the family guide asks for. Maintainers would take drop-all.
- **Fixing it in qubesd or in the agent:** qubesd owns this state ("one place per piece of state", repo guide Reuse row; #999). Maintainers would take qubesd.
- **Three call sites or a hook in `detach_network()`:** a hook there misses the shutdown and paused paths. Each of the three calls is one statement, and the error handling lives in one method. Maintainers would accept three calls.
- **Public `block_in_netvm()` or a leading underscore:** the neighbours `attach_network()` and `detach_network()` are public. Public fits.
- **An `attached` flag or a second writer:** the flag reuses the existing rm/write/signal sequence. That fits C3.7 and #999 ("duplicates some of the code").
- **Logging or silently ignoring QubesDB errors:** both patterns exist. Logging matches `qubesvm.py`.
- **Bare issue line or `Fixes`:** the chains still exist in the netvm and #6733 is closed as EOL. The bare line follows the guide's rule for related work.

I checked the code against fb2b66d8:
- A netvm reset to default reaches the new code. `property-pre-reset:netvm` fires `property-pre-set:netvm`, which calls `block_in_netvm()` after the detach.
- `apply_deferred_netvm()` passes `newvalue=self.netvm`, so the replay condition skips exactly the replay.
- Setting the current netvm again skips the drop, and the rules are published again right after.
- The paused branch drops the rules in the old netvm, and `net-domain-connect` publishes them in the new one.

CHOICE: Keep the bare `QubesOS/qubes-issues#6733` line rather than `Fixes`. The patch closes the stale-rule window but leaves the chains in place, and #6733 asks for them to be cleaned up. The guide (section 5) reserves `Fixes` for a full fix and says the builder's notifier labels the issue on it.

VERDICT: ready after the non-blocking changes
