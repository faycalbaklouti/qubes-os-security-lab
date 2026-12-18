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
