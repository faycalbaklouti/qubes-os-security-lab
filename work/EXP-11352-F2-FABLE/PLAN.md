# Plan: a net qube keeps a qube's firewall rules after the qube has left

Item EXP-11352-F2-FABLE. Plan and patch: Claude Fable 5.2 (15 Dec, attempt 6), revised by Claude Opus 5.5 from 10:13 UTC that day under the writer rule of 15 Dec (Fable 5.2 constrained, Fable 5.1 failing too); texts: Claude Opus 5.5. The final text layout follows D2.6 of the description skill (testing in its own bold fold, rule of 15 Dec ~17:00 UTC). Code excerpts, quotes and links are in `plan-evidence.md` (E1 to E14). This plan replaces the one judged in rounds 1 and 2; "Earlier rounds" at the end says what each critique changed.

## Problem

A net qube keeps the last firewall rules qubesd published for a client address after that client stops, changes its net qube or is deleted. The next qube that connects with the address is filtered by those rules until `qubes-firewall` has loaded its own, which takes as long as the DNS lookups of its hostname rules or as long as the service is busy with another qube. On stock Qubes OS 4.3.2 the uplink saw 266 to 629 packets per run that the qube's current rules forbid, over 2.4 to 5.8 s, in four scenarios, and none on a net qube that had never seen the address (E1, E14). marmarek's stated design (2019): "until those rules are loaded, traffic from appropriate vif interface is blocked" (E10).

## Options for the code

- A. Agent: `apply_rules_family()` empties an existing chain before it resolves hostnames (qubes-core-agent-linux, about 3 lines).
- B. qubesd: when a qube stops or leaves a net qube, replace the rules published for its addresses with a drop-all rule set (qubes-core-admin only).
- C. Both: qubesd removes the entries, the agent deletes the chain (what #6733 literally asks for).
- D. qubesd: publish the rules before `attach_network()` on a netvm change.
- E. Agent: `vif-route-qubes` empties the address's chain when its interface goes away.

## Trade-offs

- The stale rules are published state. The agent applies every `/qubes-firewall/<ip>/` entry again at each reload (any DNS change in the net qube) and at service start (E11), and it can't tell a stale entry from a current one. So A and E alone don't hold: the next reload fills the chain with the departed qube's rules again.
- A also misses the busy-service case (F2-3) and makes every running qube with a hostname rule lose new connections for the lookup time at each reload. The agent guide lists "Changing proxy, firewall or DNS behaviour beyond the issue" under Avoid.
- E is synchronous with the interface, which B is not. But an HVM's stubdomain interface and its PV interface share one address, so the offline event of the first would empty the chain the second still uses (E12).
- C breaks a new qubesd with a released agent: a missing `policy` is a parse error with a desktop notification in the net qube (E4). The family guide lists upgrade compatibility among what reviewers ask for.
- D changes nothing that was measured: in F2-4 the rules are published before the domain exists and the old ones still apply for 5.8 s.
- B changes the state where it is written. qubesd is the only writer of these entries and the only place that knows when a qube stops or leaves. `{"policy": "drop"}` is what qubesd already publishes for a qube with an empty rule list (`Firewall.qdb_entries()`), so every released agent, and any other firewall implementation, already handles it. Cost: a few QubesDB writes per stop; the chain stays, with one reject rule.
- B doesn't close one case, which the PR states as its limitation: a qube that leaves and returns while `qubes-firewall` is busy the whole time still meets its old chain (measured on stock and with the fix, E14). Closing it needs an agent change on top of B; that goes into our tracker, not into this PR.

## Options for what goes where

1. A new qubes-issues ticket `[sec:low]` plus the PR (what the brief asks for).
2. A short comment on the closed QubesOS/qubes-issues#6733 ("Affects 4.3", what was shown, PR and proof links) plus the PR, which carries the explanation and the `[sec:low]` tag.

#6733 (2021, closed "not planned" by the EOL bot in 2023) reports this state and names both races; a member answered "worth checking the scope for a race, but I don't think it can happen" (E8). The issue-tracking page says: "leave a comment on the existing bug report issue rather than opening a new one, even if the existing bug report is closed", and for an EOL closure "please leave a comment saying so. We will reopen the issue" (E8). Our own rule is the same: work on the existing item, no duplicate.

## Choice

**B with 2.** Evidence of the maintainers' preference: the stated design (E10); one owner per piece of state (core-admin guide, Reuse row; marmarek on #999); no behaviour change beyond the bug and upgrade compatibility (guides); QubesDB error handling as merged in #982 (E13); the tracker rule for EOL-closed issues (E8). The ticket text the brief asks for is still written, as `issue.md` in the proof folder, and kept out of the queue: it is there in case the maintainers ask for a separate issue.

## The patch (qubes/vm/mix/net.py, one commit on `main`)

- `reload_firewall_for_vm(vm, attached=True)`: with `attached=False` the existing loop writes `{"policy": "drop"}` for each address of the qube. It skips an address that another running qube on this net qube has (two qubes that share a manually set address and are used in turn, E6): without that condition the second qube lost its network when the first one's shutdown was handled, on the built package.
- `block_in_netvm()` on the leaving qube: calls the above for `self.netvm` and holds the one error policy. No net qube: nothing. Net qube's QubesDB not connected (`untrusted_qdb` is `None`, as in `ext/audio.py` and `ext/block.py`): nothing is written. Failing (`qubesdb.Error`): a warning in the qube's log. In both cases the caller goes on. Both happen when the net qube is shutting down; then its rules are gone anyway. Ordinary rule publication keeps raising as on `main`.
- Three callers, one statement each: `on_domain_shutdown_net` (after the existing loop); `on_property_pre_set_netvm` for a paused qube, when the change is requested; and after `detach_network()` has succeeded, unless the event only applies a deferred change (`newvalue` is then `self.netvm` already). `property-pre-set:netvm` is the one place where `self.netvm`, `ip` and `ip6` still describe the net qube being left (E5).
- Left alone: the agent, the attach order, the chains and entries themselves.

## Tests and proof

- Unit: `test_147_netvm_change_firewall` and `test_181_shutdown_firewall` in `TC_00_NetVMMixin`, with `TestQubesDB`. Base arm, fix arm and one-change mutants (each sub-test must fail for its mutant); CI's pytest, pylint, mypy and black on `main` and on the branch.
- Live: RPM built from tag `v4.3.53` plus the commit, in dom0 of a bare-metal Qubes OS 4.3.2 host, net qubes on the released agent: stock, patched, stock again. Per arm the control and the four scenarios, the limitation case, a fast-lookup run, IPv6, a Debian 13 net qube, and the must-keep-working list of NOTES.md (start, restart, poweroff from inside, rule change on a running qube, netvm changes to another, to none, to the default, while paused; net qube restart; clients and disposables stopped while their net qube shuts down; shared manual address in turn and overlapping; `net.fake-ip`; an HVM with a stubdomain interface; `qubes-firewall` restart). qubes-mirage-firewall is not run.

## Texts

- Commit: unprefixed imperative subject as in this file's history (E9); body with cause, change, why drop-all and not removal, and the limitation; last line a bare `QubesOS/qubes-issues#6733` (the chains still exist, so not `Fixes`).
- PR: title is the subject plus ` [sec:low]`. Visible text: what breaks; `Security grounds:` (software in the qube, malicious or not, what it controls, the firewall boundary, the precondition and how common, what was shown); cause and fix; the limitation; the affected release. Then the bold Testing and verification fold (setup, table, results, untested scope, merge checks, proof link), then the trace folds: stock, patched, reverted, regression, fast lookups with IPv6 and Debian 13, unit and CI. Then `Related to QubesOS/qubes-issues#6733`, the model line, the disclosure.
- Comment on #6733, posted after the PR is open: "Affects 4.3.", the answer to the race question in two sentences, PR and proof links, the parenthesised disclosure.

## Earlier rounds

Rounds 1 to 4 judged an earlier plan and patches; part of that work was written by Claude Opus 5.5 while Fable was unreachable, so plan, patch and texts were written again by Fable and are judged again from this round on. What the critiques changed, all kept here: the shared-address condition (round 1); the drop only after a successful detach, not when a deferred change is applied, and QubesDB errors that can't abort the shutdown handlers (round 2); the error policy only for the drop, in one place for all three callers (round 3); a method name that says what it does (round 4). Rounds 5 to 7 judged the code Fable wrote again (tree d0e84af4) and were cut off when the lane stopped; their complete critiques changed the commit message twice and the test fixture (round 7: `self.nonetvm` instead of a fifth qube). Round 8 judges the result (tree d4cc5022, same `net.py`), round 9 is its shape review. From 10:13 UTC on 15 Dec the writer is Claude Opus 5.5, under the 15 Dec rule for the time Fable 5.2 is constrained: the commit message, the round-7 test change and the texts. Rounds 10 to 16 (15 Dec, final tree 4477a14e): the patch rounds 10, 12 and 14 got only GPT 6.3 Astra (no blocking point; both Gemini critics timed out), and their points changed only the commit message (three sentences; final commit 2df43bba); the shape rounds 13 and 15 were clean, round 15 with all three families; round 16 judges the final commit message. The PR text (item `-pr`) and the #6733 comment (item `-6733`) went through their own rounds; every valid critic in rounds 8 to 15 and in the text rounds chose "B with 2". Out of scope and recorded in TRACKER-NOTES.md: the busy-service case, a failed start, an address changed by hand on a running qube, `ipv6` switched off before the stop, a stop while qubesd is down, one slow lookup stalling the service for every qube.
