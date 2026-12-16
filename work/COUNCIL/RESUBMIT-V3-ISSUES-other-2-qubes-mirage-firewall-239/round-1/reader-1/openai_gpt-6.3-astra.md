1. The Mirage firewall can let traffic through to a blocked host when DNS resolution fails. PR #244 fixes that and restores DNS behind an OpenBSD-like net qube. The issue remains open for a separate, rare DNS port collision between the firewall and a client.

2. Users who block hosts by name and otherwise allow traffic lose that protection when DNS fails. Behind an OpenBSD-like net qube, hostname rules also block legitimate traffic that should be allowed. Separately, a DNS reply can reach the wrong recipient, although that was demonstrated only in a harness.

3. PR #244 routes DNS queries through the gateway behind an OpenBSD-like net qube and drops packets when a hostname in a `drop` rule cannot be resolved. It leaves the port collision unresolved.

4. Resolving through the gateway restores hostname filtering where the firewall has no uplink interface. Dropping packets on lookup failure prevents a later `accept` rule from defeating the block. Why this particular failure policy was chosen over alternatives is not stated.

5. I'd check whether an unresolved `drop dsthost=` rule also blocks unrelated destinations, whether filtering recovers when DNS returns, and whether the remaining port collision warrants a separate issue. I'd also want to see the harness results for that collision.

6. I would have skimmed these sentences:
   - “A failed lookup skips the `drop dsthost=` rule, so the next `accept` lets the packet through.”
   - “This includes timeouts in the normal setup.”
   - “I posted my Qubes OS 4.3.2 test results there.”
   - “Written with AI assistance: AI models found these bugs, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check the evidence for the remaining port collision, since that's the reason the issue is still open.
