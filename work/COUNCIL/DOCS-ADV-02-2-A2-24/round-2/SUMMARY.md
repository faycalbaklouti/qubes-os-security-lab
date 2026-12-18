# Council DOCS-ADV-02-2-A2-24, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 37 s |
| reader 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-24/round-2/cut-24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If you enabled it, write each qube's firewall as an allow-list, as [Workaround](#workaround) describes." WITH "If you enabled it, use an [allow-list](#workaround) for each qube."
- REPLACE "It is still worth fixing: users may believe a qube is restricted when its firewall silently lets traffic through." WITH "Users may believe a qube is restricted when its firewall silently lets traffic through."
- DELETE "Placed outside the QSB folder by the third review pass."
- REPLACE "One line: match the protocol with `meta l4proto`, as the pull request does" WITH "One line: match the protocol with `meta l4proto`"
- REPLACE "Allow-list rule sets are not bypassed." WITH "Allow-lists fail closed."
- REPLACE "Both checks are safe in dom0. The first lists qubes with the `ipv6` feature set. The second marks qubes with protocol `drop` rules as `CHECK`." WITH "Both checks are safe in dom0. They list qubes with `ipv6` set and mark those with protocol `drop` rules as `CHECK`."
- REPLACE "The fix changes one line in `qubesagent/firewall.py:549`. It builds the rule with `' meta l4proto {}'.format(proto)` instead of `' ip6 nexthdr {}'.format(proto)`." WITH "At `qubesagent/firewall.py:549`, the fix replaces `ip6 nexthdr` with `meta l4proto`."
- DELETE "With the released `qubes-core-agent-4.3.48`, 4 PadN packets passed the two `drop` rules. With the fix, 0 did."
- DELETE "The rules were `drop proto=udp`, `drop proto=tcp dstports=80` and `accept` in the first row. The other rows used `accept proto=tcp dstports=443` or `accept proto=udp dstports=53531`, then `drop`."
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a clone:"
- REPLACE "The pull request has carried that tag since 16 December 2026 and opens with the security grounds." WITH "The pull request opens with the security grounds."

### Reader

1. This advisory describes a firewall bypass in Qubes OS when IPv6 is enabled. It explains which firewall policies are affected, how users can protect themselves, and how the proposed fix performed on a live system.

2. A compromised client qube with root privileges can send traffic that its firewall qube should block. This affects users who enable IPv6 and place protocol-specific drop rules before an accept rule. IPv6 is disabled by default, and default-deny allow-lists remain restrictive.

3. The fix replaces `ip6 nexthdr` with `meta l4proto` when generating IPv6 firewall rules. It also maps `icmp` to `icmpv6` and updates the unit tests.

4. The current match examines only the outer IPv6 header. The replacement follows extension headers to identify the transport protocol, so the firewall can apply the intended rule.

5. I'd ask why the live test description says packets went to port 80 when the table reports successful UDP traffic to port 53531. I'd also check whether the self-check distinguishes affected rule ordering or merely identifies candidates for manual inspection. I'd want confirmation that permitted TCP traffic still works and that the ICMPv6 mapping works on a live system.

6. I would have skimmed these sentences:

   - “This audit reports the bug upstream as a security issue: its pull request QubesOS/qubes-core-agent-linux#714 has carried the tag `[sec:low]` since 16 December 2026, and no maintainer has answered yet.”
   - “This falls outside the QSB folder because IPv6 is off by default and allow-lists fail closed.”
   - “Its path is `/usr/lib/python3.14/site-packages/qubesagent/firewall.py`.”
   - “It replaces the WITHDRAWN combined patch 05.”
   - “The verifier re-ran it independently.”
   - “No tested case gave an attacker control of the instruction pointer (`RIP`) or triggered shell or dynamic code execution, before or after the fix (`PC_CONTROLLED = 0`).”
   - “The check covered the firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch code, with static analysis and tests in isolated network namespaces.”
   - “The same day the bypass was shown end to end on bare-metal Qubes OS 4.3.2.”
   - “On 18 December 2026 this page corrected `[bug:low]` to `[sec:low]`.”
   - “The pull request opens with the security grounds.”

7. There is no collapsed “Testing and verification” section. The visible “Fix and how it was tested” section already gives the main results. I'd open the linked live proof to resolve the port discrepancy and check the regression coverage.
