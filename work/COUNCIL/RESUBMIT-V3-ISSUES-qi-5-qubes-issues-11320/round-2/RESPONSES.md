# Round 2 (plan) responses: QubesOS/qubes-issues#11320

Author: anthropic/claude-opus-5-5. Critic: GPT 6.3 Astra. Each point was checked against HW42's comments on the issue (snapshot of 16 Dec 01:58 UTC) before it was decided.

## Blocking
1. Scope overstated ("any interface"). Accepted. HW42 confirms the behaviour, but his Docker ruleset shows that another tool's own drop policy can stop the forwarding. The sentence now names the Qubes firewall as the subject: "The Qubes firewall of a net qube lets new, unsolicited packets from its uplink out of any interface that doesn't lead to a downstream qube." The examples stay.
2. History stated as fact. Accepted. HW42 marked his #3644/#8222 history as a reconstruction from old commits ("there might be some inaccuracies"). The point is now only the constraint: "A fix must keep container bridges and NetworkManager shared hotspots working (see #3644 and #8222)."
3. Fix described as installed behaviour. Accepted. The point is now "Fix: QubesOS/qubes-core-agent-linux#705 (open).", and the PR carries the explanation (ben's steer, 12 Dec, and D3.1).

## Non-blocking
- Title. Accepted in part. The critic is right that C loses the direction. It suggested "Net qubes forward unsolicited packets from uplinks to non-vif interfaces", which is 72 characters. I chose "Net qubes forward unsolicited uplink packets to non-vif interfaces [bug:mid]" (66 characters): it keeps "unsolicited" and the direction, and it fits the ISSUES.md s. 3 guide.
- Keep [bug:mid], no mention, edit in place. Kept.
- Keep the headings, release, commands and cleanup. Kept.
- "Downstream interfaces (vif*) are filtered". Rejected. The suggested rewrite ("Qubes filters traffic to downstream qubes") states a direction this lane hasn't checked in the rules or on the proof page. The current sentence makes no direction claim, and the pre-judge passed it.
- "All 3 pings went out of wg_test0". Accepted: "The counter on wg_test0 recorded all 3 packets:". The fold already says that nothing behind the dummy interface replies.
- Cause line. Accepted in shorter form, with the permalink kept: "the `qubes-firewall` table drops forwarded packets by default, but it exempts packets that don't arrive on a vif interface. The `qubes` table accepts them by default, so nothing stops these packets." This keeps HW42's two-table distinction.
- "Workaround: none tested". Accepted: removed.
- Style check again on the exact title and body. Done: 0 failures, 0 warnings.

## Result
Title and body revised as above. Round 3 is a prose round on the exact title.txt and body.md.
