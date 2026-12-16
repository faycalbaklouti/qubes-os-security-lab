# Council RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238, round 1 (prose, mirage/qubes-mirage-firewall), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 8 cuts applied, 0 not found | - | - | 344 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 1 | not stated: 3 | 138 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- DELETE "DNS itself still works."
- DELETE "Expected: only DNS to the Qubes DNS addresses on port 53 leaves the firewall."
- DELETE "Actual: the packet to 198.51.100.7:9999 leaves the firewall."
- DELETE "I think "
- DELETE "takes the `Some rule_proto, _` branch, which "
- DELETE "It already means UDP and TCP port 53 to the Qubes DNS addresses only."
- DELETE "Normal rules behave as they do on main."
- DELETE "#243 doesn't cover this point, and "

### Reader

1. This is an issue report describing two firewall-enforcement bugs in `qubes-mirage-firewall`. First, combining `specialtarget=dns` with `proto=udp` or `proto=tcp` in a `qvm-firewall` rule causes `matches_proto` to ignore `specialtarget` and forward arbitrary UDP or TCP traffic past a later `drop` rule; the report notes that PR #243 fixes this. Second, traffic between two client qubes behind the same Mirage firewall is forwarded whenever the sending qube's rules allow it (including the default `accept`), unlike Linux `sys-firewall`; that second issue is untested and noted as needing a separate PR.

2. Two things go wrong today:
   - When a user adds a `qvm-firewall` rule combining `specialtarget=dns` with `proto=udp` or `proto=tcp` followed by `drop`, `matches_proto` in `rules.ml` checks only the protocol and ports and ignores `specialtarget`. A compromised client qube can then send UDP or TCP traffic to any IP address and port past the `drop` rule instead of being restricted to the Qubes DNS servers on port 53. This affects only users who manually add a DNS rule with `proto=`, because default rules have no such rule.
   - When two client qubes sit behind the same Mirage firewall, packets from one to the other are checked only against the sending qube's rules, so with the default `accept` rule inter-qube traffic is forwarded instead of being blocked by default as on Linux `sys-firewall`. This affects users running multiple client qubes behind the same Mirage firewall with the default `accept` rule (the text does not explicitly state an attacker scenario for this second point or confirm it with a test).

3. Not stated. This text is an issue report rather than a description of a patch. For point 1, it says only that #243 fixes the problem and restricts traffic to the Qubes DNS addresses on port 53 for `proto=udp` and `proto=tcp`, without stating what #243 changes in the code. For point 2, no change is proposed yet beyond citing a comment from #243 that inter-qube traffic should probably be denied unless the user adds a rule and needs a separate PR.

4. Not stated. No implementation approach is presented here, aside from noting that point 2 needs a separate PR because denying inter-qube traffic changes behavior for existing users.

5. There is nothing to merge from this text itself, since point 1 lives in #243 and point 2 is left for a future PR. Before merging the underlying fixes, I would check or ask:
   - For #243 (point 1): how `matches_proto` handles every combination with `specialtarget=dns`, including `drop` rules, `proto=icmp`, explicit `dstports`, and non-`any` destinations, and whether that matches what `qvm-firewall` and Linux `sys-firewall` permit. I would also look for unit tests in the repository covering those `matches_proto` cases rather than relying on a live probe run with no manual re-run, and note that the reproducer shows a bash `/dev/udp` line while the test actually used an unshown Python probe and omitted a TCP reproducer.
   - For point 2: I would ask to track it in its own issue and test it first, since the report admits it was not tested. Looking at `from_client` in `rules.ml`, `{ dst = \`Client _; _ }` currently calls `classify_client_packet`; before changing it, we need a clear rule on what "unless the user adds a rule for it" means (for example, whether an explicit `dst = \`hosts` rule should still match while `dst = \`any` is rejected, or whether all inter-qube forwarding should be dropped to match Linux `sys-firewall`), how much breakage that causes for existing users, and unit plus live tests.
   - For the issue text itself: point 1 is already tied to #243 while point 2 is an untested design change, so bundling both is noisy; there are also formatting glitches (extra blank lines followed by a lowercase "the cause is in `matches_proto`").

6. Sentences I skimmed or would have skipped:
   - "Either way it gets past the firewall policy set in dom0 with `qvm-firewall`." (repeats the first two sentences and explains `qvm-firewall` to the firewall maintainer)
   - "I tested this on bare-metal Qubes OS 4.3.2." (test environment detail placed in the middle of the problem summary)
   - "On current main (`80bdb884`), the firewall forwarded UDP to 198.51.100.7:9999 and 198.51.100.7:53, past the drop rule." (specific probe targets once the bug is already clear from the first sentence and `rules.ml`)
   - "It also forwarded TCP SYNs to 198.51.100.7:80." (same reason)
   - "My run sent the same UDP packet with a small Python probe instead of bash." (unnecessary caveat right after a reproducer snippet)
   - "I tested it on the same machine and posted the result there." (housekeeping narration right before stating the #243 result)
   - "The Qubes docs say "Normally any networking traffic between qubes is prohibited for security reasons" (https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#enabling-networking-between-two-qubes)." (quoting basic Qubes firewall documentation to the firewall maintainer)
   - "Proof page with the results table and all raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/mirage__qubes-mirage-firewall__243-244/243.md" (external raw-log page for a bug that is obvious from reading six lines of `rules.ml`)

7. There is no "Testing and verification" section in this text; the testing notes are already inline in the visible body, and the only collapsed section is `Decisive lines (net qube capture on the firewall's vif, client probe results)`. I would not open `Decisive lines (...)` either. For point 1, checking lines 36 to 41 of `rules.ml` immediately confirms that `Some rule_proto, _` ignores `specialtarget`, so a `tcpdump` excerpt adds nothing I need, and post-fix verification belongs on #243 (ideally as unit tests). For point 2, the text explicitly states it was not tested, so the collapsed block does not cover it.
