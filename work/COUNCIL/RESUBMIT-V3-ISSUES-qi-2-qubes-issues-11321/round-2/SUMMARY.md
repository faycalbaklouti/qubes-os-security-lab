# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 27 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Malware in a compromised qube can keep network access that the user has just revoked in dom0." WITH "Malware in a qube can keep network access the user just revoked in dom0."
- REPLACE "On bare-metal Qubes OS 4.3.2, the existing TCP connection to port 18080 still carried data and ping still got replies." WITH "The existing TCP connection to port 18080 still carried data and ping still got replies."
- REPLACE "The existing TCP connection to port 18080 and the running ping stop, as new connections do." WITH "The existing TCP connection and ping stop, as new connections do."
- REPLACE "The firewall agent compares the port-range bounds with the port as strings" WITH "The firewall agent compares the port and range bounds as strings"
- REPLACE "compares the ports as numbers and also deletes ICMP and other entries without a port." WITH "compares ports numerically and deletes ICMP and other entries without a port."

### Reader

1. A qube can keep using an existing network connection after the user adds a firewall rule blocking it. The firewall agent misses some TCP ports in ranges and skips ICMP when clearing connection tracking entries.

2. Users who tighten firewall rules on a running qube can leave malware with network access they intended to revoke. Existing TCP connections can still carry data, and ongoing pings can still get replies.

3. QubesOS/qubes-core-agent-linux#704 compares ports numerically and deletes matching connection tracking entries for ICMP and other protocols without destination ports.

4. The firewall accepts established connections before checking per-qube rules. The agent therefore has to remove the corresponding connection tracking entries for the new rules to take effect immediately.

5. I'd check that both reproductions stop passing traffic after the fix, that ports at either end of the range are handled correctly, and that unrelated connections remain open. I'd also check how the fix handles rules restricted to a particular ICMP type.

6. I would have skimmed these sentences:

   > The existing TCP connection to port 18080 still carried data and ping still got replies.

   > The server still receives data on the old connection and ping still gets replies.

   > Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section in the rendered text. I'd open “Stock firewall qube on bare-metal Qubes OS 4.3.2” to see the observed failure and follow the proof link to check the result with the fix.
