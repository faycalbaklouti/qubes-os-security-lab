# Council DOCS-ADV-02-2-A2-24, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 45 s |
| reader 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-24/round-1/cut-24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When IPv6 is enabled for a net qube, a firewall rule that drops UDP or TCP for a qube doesn't match packets that carry an IPv6 extension header. Root in that qube can send such packets past the rule." WITH "With IPv6 enabled on the net qube, root in a client qube can bypass UDP or TCP drop rules with an IPv6 extension header."
- REPLACE "This audit reports the bug upstream as a security issue: its pull request [QubesOS/qubes-core-agent-linux#714][pr714] has carried the tag `[sec:low]` since 16 December 2026, and no maintainer has answered yet." WITH "Upstream [QubesOS/qubes-core-agent-linux#714][pr714] has carried `[sec:low]` since 16 December 2026. No maintainer has answered yet."
- REPLACE "The page is in this folder because a default installation is not affected: IPv6 is off unless you opt in, and allow-list rule sets fail closed." WITH "This falls outside the QSB folder because IPv6 is off by default and allow-lists fail closed."
- REPLACE "It is still worth fixing, because a firewall rule that silently stops matching leaves the user believing a qube is restricted when it isn't." WITH "Users may believe a qube is restricted when its firewall silently lets traffic through."
- REPLACE "This holds for all three protocols (`proto=tcp`, `proto=udp`, `proto=icmp`)." WITH "This applies to TCP, UDP and ICMP."
- REPLACE "The test reads only byte 6 of the outer IPv6 header. It does **not** walk past IPv6 extension headers." WITH "The test reads only byte 6 of the outer IPv6 header, without following extension headers."
- DELETE "Examples are `drop proto=udp` and `drop proto=tcp dstports=80`."
- REPLACE "The same mismatch also breaks allow-lists the other way. An `accept proto=udp dstports=N` rule drops UDP packets that carry the header, which the live test showed too." WITH "The live test also showed that `accept proto=udp dstports=N` fails to match UDP packets with the header, so the final `drop` rejects them."
- REPLACE "Sending these packets needs `CAP_NET_RAW`. As a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`. A default app qube gives root through passwordless sudo." WITH "Sending these packets needs `CAP_NET_RAW`. As a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`."
- DELETE "The audit found the bug in these versions:"
- REPLACE "Both checks are safe to run in dom0. The first lists every qube with the `ipv6` feature set. The second prints `CHECK` and the name of each qube whose firewall has a `drop` rule for a protocol." WITH "Both checks are safe in dom0. The first lists qubes with the `ipv6` feature set. The second marks qubes with protocol `drop` rules as `CHECK`."
- REPLACE "A qube that the second check lists is affected when its net qube has IPv6 enabled and the `drop` rule comes before an `accept`." WITH "A qube marked `CHECK` is affected if its net qube has IPv6 enabled and `drop` precedes `accept`."
- DELETE "Pull request [#714][pr714] carries the same change."
- REPLACE "Before that, the bug was shown with `ip netns` in isolated Linux kernel network namespaces." WITH "An earlier `ip netns` test reproduced the bug in isolated Linux network namespaces."
- DELETE "The sysctl doesn't help."
- DELETE "Connection tracking doesn't help either."
- REPLACE "A separate check asked whether these firewall bugs could also give an attacker control of a program's instruction pointer (`RIP`), or reach shell or dynamic code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`)." WITH "No tested case gave an attacker control of the instruction pointer (`RIP`) or triggered shell or dynamic code execution, before or after the fix (`PC_CONTROLLED = 0`)."
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and rerun command"
- REPLACE "On 18 December 2026 the tag was corrected. The page said the pull request is rated `[bug:low]`. Since 16 December 2026 its title carries `[sec:low]`, and its description opens with the security grounds." WITH "On 18 December 2026 this page corrected `[bug:low]` to `[sec:low]`. The pull request has carried that tag since 16 December 2026 and opens with the security grounds."
- REPLACE "Finding ID, the third-pass review and the reproducer (links)" WITH "Finding ID, third-pass review and reproducer"

### Reader

1. This advisory describes a flaw in how the Qubes firewall matches IPv6 traffic against protocol rules. It explains which configurations are affected, how to avoid the problem, and how the proposed fix performed on a live Qubes system.

2. Users who enabled IPv6 on their net qube and placed protocol-specific drop rules before an accept rule may have less protection than they expect. Root in a client qube can send traffic that the firewall should block. IPv6 is off by default, and allow-lists with a final drop rule fail closed.

3. The fix replaces `ip6 nexthdr` with `meta l4proto` when generating IPv6 firewall rules. It also maps `icmp` to `icmpv6` and updates the unit tests.

4. The existing match reads only the outer IPv6 header. The replacement follows extension headers to identify the transport protocol, so the firewall can apply the intended rule.

5. I'd check whether the live test covered ICMPv6 and whether ordinary permitted TCP traffic still passed. The TCP allow-list row shows zero packets before and after, but doesn't say which packets the test sent. I'd also ask whether the missing IPv6-disable rules mentioned in Advisory 49 affect the conclusion that default installations are unaffected.

6. I would have skimmed or skipped these sentences:

   - “Upstream [QubesOS/qubes-core-agent-linux#714][pr714] has carried `[sec:low]` since 16 December 2026.”
   - “No maintainer has answered yet.”
   - “This falls outside the QSB folder because IPv6 is off by default and allow-lists fail closed.”
   - “The live `firewall.py` (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`) is identical to upstream `573c5c057134`.”
   - “Its path is `/usr/lib/python3.14/site-packages/qubesagent/firewall.py`.”
   - “The rules were `drop proto=udp`, `drop proto=tcp dstports=80` and `accept` in the first row.”
   - “The other rows used `accept proto=tcp dstports=443` or `accept proto=udp dstports=53531`, then `drop`.”
   - “The verifier re-ran it independently.”
   - “No tested case gave an attacker control of the instruction pointer (`RIP`) or triggered shell or dynamic code execution, before or after the fix (`PC_CONTROLLED = 0`).”
   - “The check covered the firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch code, with static analysis and tests in isolated network namespaces.”
   - “Unpatched, these bugs can let unwanted packets through.”
   - “The same day the bypass was shown end to end on bare-metal Qubes OS 4.3.2.”
   - “On 18 December 2026 this page corrected `[bug:low]` to `[sec:low]`.”
   - “The pull request has carried that tag since 16 December 2026 and opens with the security grounds.”
   - “Models used: finding by a model the records don't name, verification by Kimi K3 and Claude Opus 5.5, fix by Claude Opus 5.5 and Claude Fable 5.2, fix review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.”

7. There's no collapsed section called “Testing and verification” in this rendering. I would read the visible “Fix and how it was tested” section and open the linked live proof to check what the TCP allow-list test actually exercised.
