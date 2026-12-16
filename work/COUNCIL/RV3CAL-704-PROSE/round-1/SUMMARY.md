# Council RV3CAL-704-PROSE, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 40 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RV3CAL-704-PROSE/round-1/cut-body-r1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube can keep using a connection to a blocked port range, or a connection without a port such as ICMP, GRE or ESP, after the user tightens its firewall rules, although its net qube should stop it." WITH "When a user tightens firewall rules, a compromised qube can keep using connections its net qube should block: those to a newly blocked port range or without a port (ICMP, GRE or ESP)."
- REPLACE "I showed this on Qubes OS 4.3.2. With qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an old connection to port 18080 after `drop proto=tcp dstports=2000-20000`, and a running ping kept its replies after `drop proto=icmp`. With this change both stopped, on Fedora 44 and Debian 13 firewall qubes." WITH "On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`. Ping still got replies after `drop proto=icmp`. Both stopped with the fix."
- REPLACE "The forward chain accepts established traffic before any per-qube rule, so qubes-firewall deletes the conntrack entries of connections that the new rules block." WITH "The forward chain accepts established traffic before per-qube rules, so qubes-firewall must delete newly blocked connections from conntrack."
- REPLACE "It compares the bounds of a port range as strings, so a connection to port 18080 does not match 2000-20000. And it skips entries without a destination port, so ICMP, GRE and ESP flows keep going." WITH "It compares port ranges as strings, so 18080 falls outside 2000-20000. It also skips entries without a destination port."
- REPLACE "Keep entries without a port and handle them the way the nft rules do: port and DNS rules never match them, and an "icmp" rule also covers ICMPv6." WITH "Check portless entries as nft does: port and DNS rules never match them, and `icmp` also covers ICMPv6."
- REPLACE "A rule's ICMP type must also match the entry's, so that `drop proto=icmp icmptype=13` does not cut a running ping and `icmptype=8` does." WITH "Match the rule's ICMP type against the entry's so dropping type 13 leaves ping running and dropping type 8 stops it."
- REPLACE "Take the destination from the original direction." WITH "Use the original destination."
- REPLACE "The first commit only carries the ICMP type next to the port and doesn't change behaviour. The second is the fix, and the third adds the tests. Each one passes the repository's tests on its own." WITH "The first commit records the ICMP type alongside the port without changing behaviour. The next two fix the bug and add tests, respectively."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2 with firewall qubes running stock 4.3.48 code, this series or the series without the fix commit, as RPMs on Fedora 44 and a copied file on Debian 13." WITH "Each commit passes the repository's tests. On bare-metal Qubes OS 4.3.2, I tested stock 4.3.48, this series and the series with the fix reverted (Fedora 44 RPMs, Debian 13 file copies)."
- REPLACE "With the stock and the reverted code, a client's old connection to port 18080 and its ping survived every rule change." WITH "With stock and reverted code, the existing connection to port 18080 and the ping survived every rule change."
- REPLACE "The client's allowed connection to port 30000 kept going in every arm, and after `qvm-firewall reset` new connections worked and qubes-firewall logged no error." WITH "The allowed connection to port 30000 survived every run. After `qvm-firewall reset`, new connections worked and qubes-firewall logged no error."

### Reader

1. Tightening a qube's firewall rules doesn't always stop existing connections. The fix makes conntrack cleanup follow the same rules as nftables for port ranges and protocols without ports.

2. A compromised qube can keep communicating over an established connection after the user blocks its destination port range or protocol. This affects users relying on firewall changes to cut off existing traffic.

3. It compares port numbers numerically, evaluates portless connections against the applicable rules, and matches ICMP types. It uses the original destination and deletes matching conntrack entries by ICMP type or protocol number where appropriate.

4. The forward chain accepts established traffic before evaluating per-qube rules. Removing newly blocked connections from conntrack is therefore necessary. Why the original destination matters isn't stated.

5. I'd check that cleanup removes only connections the new rules block, especially with overlapping rules, ICMPv6 and translated destinations. Does deleting by protocol number leave other qubes' connections intact? Were GRE and ESP tested?

6. I would have skimmed these sentences:

   > On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`.

   > The first commit records the ICMP type alongside the port without changing behaviour.

   > The next two fix the bug and add tests, respectively.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.

7. Yes. The opening already tells me the TCP and ping results. I'd open the section to see which other protocols were tested and whether connections that should remain allowed survived the rule change.
