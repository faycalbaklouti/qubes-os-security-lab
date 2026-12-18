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
