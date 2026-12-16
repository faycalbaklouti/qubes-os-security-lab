# Council RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239, round 1 (prose, mirage/qubes-mirage-firewall), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 68 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239/round-1/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube, sending its own packets, can reach a host that the user blocked in its firewall rules." WITH "A compromised client qube can reach a host the user blocked in its firewall rules."
- REPLACE "I tested this on bare-metal Qubes OS 4.3.2. On main (`80bdb884`), the firewall let TCP SYNs to the blocked address through in two setups: behind an OpenBSD-like net qube, and in the normal setup while DNS wasn't answering." WITH "On bare-metal Qubes OS 4.3.2, main (`80bdb884`) let TCP SYNs to the blocked address through behind an OpenBSD-like net qube and in the normal setup while DNS wasn't answering."
- REPLACE "So no `dsthost=` name ever resolves there." WITH "No `dsthost=` name resolves there."
- REPLACE "When a lookup fails, the `drop dsthost=` rule is skipped, and the next `accept` lets the packet through. In the normal setup this also happens whenever the firewall's own lookup times out." WITH "A failed lookup skips the `drop dsthost=` rule, so the next `accept` lets the packet through. This includes timeouts in the normal setup."
- REPLACE "To pick a source port for its own DNS query, the firewall checks the outgoing tuple." WITH "The firewall checks the outgoing tuple when choosing its DNS source port."
- REPLACE "So the firewall can pick an external port that a client's DNS flow already holds." WITH "The firewall can therefore reuse a client's external DNS port."
- REPLACE "A reply can't move from one client to another, and the chance is very low." WITH "This is very unlikely and can't redirect replies between clients."
- REPLACE "I showed this with a harness against the real mirage-nat 3.1.0, not in a live run." WITH "Only a harness using the real mirage-nat 3.1.0 showed this."
- REPLACE "I tested it on Qubes OS 4.3.2 and posted the result there." WITH "I posted my Qubes OS 4.3.2 test results there."
- REPLACE "Point 3 is not part of #244, so this issue stays open for it." WITH "This issue stays open for point 3, which #244 doesn't cover."
- REPLACE "an unresolved accept rule is skipped, so the final `drop` drops its traffic." WITH "the final `drop` blocks traffic when the unresolved accept rule is skipped."
- REPLACE "To reproduce point 2 on main, in the normal setup, run these in dom0:" WITH "To reproduce point 2 on main in the normal setup, run in dom0:"
- REPLACE "Proof page with the results table and raw logs:" WITH "Results table and raw logs:"

### Reader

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
