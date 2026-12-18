# Council DOCS-ADV-02-2-A2-24, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 31 s |
| reader 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-24/round-3/cut-24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This audit reports the bug upstream as a security issue: its pull request [QubesOS/qubes-core-agent-linux#714][pr714] has carried the tag `[sec:low]` since 16 December 2026, and no maintainer has answered yet." WITH "Upstream [QubesOS/qubes-core-agent-linux#714][pr714] has carried `[sec:low]` since 16 December 2026."
- DELETE "The attacker is root in a qube with IPv6 enabled."
- REPLACE "It is still worth fixing: users may believe a qube is restricted when its firewall silently lets traffic through." WITH "Users may believe a qube is restricted when its firewall silently lets traffic through."
- REPLACE "Tag of this audit" WITH "PR tag"
- REPLACE "Allow-list rules, see [Workaround](#workaround)" WITH "[Allow-list rules](#workaround)"
- REPLACE "The live `firewall.py` (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`) is identical to upstream `573c5c057134`. Its path is `/usr/lib/python3.14/site-packages/qubesagent/firewall.py`." WITH "The installed `/usr/lib/python3.14/site-packages/qubesagent/firewall.py` (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`) matches upstream `573c5c057134` byte for byte."
- REPLACE "Both checks are safe in dom0. They list qubes with `ipv6` set and mark those with protocol `drop` rules as `CHECK`." WITH "These safe dom0 checks list qubes with `ipv6` set and flag protocol `drop` rules with `CHECK`."
- DELETE "The same day the bypass was shown end to end on bare-metal Qubes OS 4.3.2."
- REPLACE "On 18 December 2026 this page corrected `[bug:low]` to `[sec:low]`." WITH "18 December 2026: corrected `[bug:low]` to `[sec:low]`."
- REPLACE "The finding ID is `H12-03`. The original report is [`h12-net-fw-whonix`](../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json)." WITH "Finding `H12-03`: [original report](../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json)."

### Reader

1. The advisory describes a firewall bypass in Qubes OS when IPv6 is enabled. A client qube can send traffic that its firewall should block because the firewall checks the wrong protocol field. The page explains how to identify affected configurations, work around the problem and verify the fix.

2. Users who enable IPv6 on their net qube and place protocol-specific drop rules before an accept rule can have traffic escape those restrictions. The attacker needs `CAP_NET_RAW` inside the client qube, which normally grants passwordless sudo. IPv6 is off by default, and default-deny allow-lists remain restrictive.

3. The fix replaces `ip6 nexthdr` with `meta l4proto`, maps `icmp` to `icmpv6` and updates the unit tests. The live test showed that all four previously permitted packets were blocked after the fix.

4. `meta l4proto` follows IPv6 extension headers to identify the actual transport protocol. This lets the firewall enforce the intended rules without requiring users to change their policies.

5. I'd check whether the absolute claim that the kernel skips *all* extension headers is supported. I'd also check that the self-check recognizes the installed firewall's output correctly. The TCP allow-list test shows that prohibited traffic stayed blocked, but did permitted TCP traffic still work? The live test explicitly excludes ICMPv6, so I'd check what the separate verification established for that protocol. Finally, I'd check the workaround links: the explicit anchor and the linked fragment differ.

6. I would have skimmed or skipped these sentences:

   - “Upstream [QubesOS/qubes-core-agent-linux#714][pr714] has carried `[sec:low]` since 16 December 2026.”
   - “The attacker can send traffic past `drop` rules that its firewall qube enforces for it.”
   - “The installed `/usr/lib/python3.14/site-packages/qubesagent/firewall.py` (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`) matches upstream `573c5c057134` byte for byte.”
   - “It replaces the [WITHDRAWN combined patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch).”
   - “The rules were `drop proto=udp`, `drop proto=tcp dstports=80` and `accept` in the first row.”
   - “The other rows used `accept proto=tcp dstports=443` or `accept proto=udp dstports=53531`, then `drop`.”
   - “The verifier re-ran it independently.”
   - “No tested case gave an attacker control of the instruction pointer (`RIP`) or triggered shell or dynamic code execution, before or after the fix (`PC_CONTROLLED = 0`).”
   - “The check covered the firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch code, with static analysis and tests in isolated network namespaces.”
   - “18 December 2026: corrected `[bug:low]` to `[sec:low]`.”
   - “The pull request opens with the security grounds.”

7. There is no collapsed “Testing and verification” section in this rendering. The visible “Fix and how it was tested” section already gives me the decisive results. I'd open the linked live proof to check the permitted-traffic regression coverage before merging.
