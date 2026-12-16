# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 33 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321/round-1/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When the new firewall rule is a TCP port range or blocks ICMP, `sys-firewall` leaves the qube's existing connections open and blocks only new ones." WITH "When a new rule blocks a TCP port range or ICMP, `sys-firewall` blocks only new connections."
- REPLACE "I tested this on bare-metal Qubes OS 4.3.2 and added `drop proto=tcp dstports=2000-20000` and `drop proto=icmp`. An old TCP connection to port 18080 kept carrying data and a running ping kept getting replies. A new connection to port 18080 was refused." WITH "On bare-metal Qubes OS 4.3.2, the existing TCP connection to port 18080 still carried data and ping still got replies. A new connection to the same port was refused."
- REPLACE "Wait 5 seconds. Then run `sudo conntrack -L -s <client IP>` in `sys-firewall`, and watch the ping and the data on the TCP connection." WITH "After 5 seconds, run `sudo conntrack -L -s <client IP>` in `sys-firewall` and watch the ping replies and TCP data."
- REPLACE "Both conntrack entries stay in `sys-firewall`, the server keeps receiving data on the old connection, and the ping keeps getting replies." WITH "Both conntrack entries remain in `sys-firewall`. The server still receives data on the old connection and ping still gets replies."
- REPLACE "It also skips conntrack entries that have no destination port, such as ICMP:" WITH "It skips conntrack entries without a destination port, such as ICMP:"
- REPLACE "The forward chain accepts established connections before the per-qube rules, so the agent has to delete those entries itself." WITH "The forward chain accepts established connections before the per-qube rules, so the agent must delete those entries."
- REPLACE "Workaround: restart the qube after you tighten its rules, so its old connections end." WITH "Workaround: restart the qube after tightening its rules to end old connections."

### Reader

1. A compromised qube can keep using network connections after the user blocks them in dom0. The firewall agent fails to remove some established connections because it compares port numbers as strings and skips protocols without destination ports.

2. Users who tighten firewall rules on Qubes OS 4.3.2 can still have traffic flowing over existing TCP connections and ongoing pings, even though the new rules block new connections.

3. Not stated. The report identifies the two causes and links to fix PR #704, but doesn't describe the implementation.

4. The firewall accepts established connections before evaluating per-qube rules, so the agent must remove matching conntrack entries for new restrictions to take effect immediately.

5. I'd check that the fix stops both existing flows, preserves unrelated connections, and handles port-range boundaries correctly. I'd also check that ICMP rules with specific types don't remove unrelated ICMP traffic.

6. I would have skimmed these sentences:
   - “The same code is on `main`.”
   - “The full log and the run with the fix are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md).”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Stock firewall qube on bare-metal Qubes OS 4.3.2” to check the original observations, then follow the proof link for the results with the fix.
