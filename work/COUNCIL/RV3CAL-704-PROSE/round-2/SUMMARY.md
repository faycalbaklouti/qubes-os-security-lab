# Council RV3CAL-704-PROSE, round 2 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 33 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RV3CAL-704-PROSE/round-2/cut-body-r2.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It compares port ranges as strings, so 18080 falls outside 2000-20000. It also skips entries without a destination port." WITH "It compares port ranges as strings, putting 18080 outside 2000-20000, and skips entries without a destination port."
- REPLACE "Match the rule's ICMP type against the entry's so dropping type 13 leaves ping running and dropping type 8 stops it." WITH "Match ICMP types so dropping type 13 leaves ping running and dropping type 8 stops it."
- REPLACE "On bare-metal Qubes OS 4.3.2, I tested stock 4.3.48, this series and the series with the fix reverted (Fedora 44 RPMs, Debian 13 file copies)." WITH "On bare-metal Qubes OS 4.3.2, I tested stock 4.3.48 and this series with and without the fix commit (Fedora 44 RPMs, Debian 13 file copies)."
- REPLACE "With stock and reverted code, the existing connection to port 18080 and the ping survived every rule change." WITH "With stock and reverted code, the 18080 connection and ping survived every rule change."
- REPLACE "With this series, the 18080 connection stopped under `drop proto=tcp dstports=2000-20000`, and the ping stopped under `drop proto=icmp icmptype=8` and `drop proto=icmp` but kept going under `icmptype=13`." WITH "With this series, the range rule stopped the 18080 connection, and dropping ICMP type 8 or all ICMP stopped ping, but dropping type 13 didn't."
- REPLACE "The client sends 100 bytes every 0.2 s on each connection and pings every 0.2 s." WITH "Every 0.2 s the client sends 100 bytes on each connection and pings."

### Reader

1. Tightening firewall rules can leave existing connections open because qubes-firewall misreads port ranges and skips protocols without ports. The patch makes conntrack cleanup follow the same matching rules as nftables.

2. Users who tighten a qube’s firewall rules can still receive traffic from that qube at destinations they just blocked. A compromised qube can keep an existing TCP connection open or continue sending ICMP traffic despite the new rules.

3. The patch compares port bounds numerically, handles protocols without ports, matches ICMP types and ICMPv6, and uses the original destination. It also selects conntrack entries for deletion by ICMP type or protocol number where appropriate.

4. The forward chain accepts established traffic before consulting per-qube rules. The firewall therefore has to remove newly blocked connections from conntrack without disrupting connections the new rules still allow.

5. I’d check that deleting an ICMP entry leaves other permitted types and other qubes’ traffic alone. I’d also check how the original destination is handled with NAT, and whether the tests cover IPv6, GRE and ESP as well as TCP and ping.

6. I skimmed these sentences:
   - “I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.”

7. Yes. The visible examples establish the TCP and ping failures, but the patch covers more protocols and changes which entries get deleted. I’d want to see which cases were tested and whether permitted connections survived.
