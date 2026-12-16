# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321/round-3/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "that blocks" WITH "blocking"

### Reader

1. A new firewall rule can block a port range or ICMP while existing connections continue to work. The report flags this as a security issue of medium priority.

2. Users who expect a new firewall rule to stop existing traffic can still have connections that the rule should block.

3. Not stated.

4. Not stated.

5. Does the rule block new connections immediately? Should it also terminate existing ones? I'd check both cases for port ranges and ICMP, and verify that unrelated connections survive the fix.

6. None. I read the entire title.

7. No “Testing and verification” section is visible. I'd open one to see whether traffic still passes after the rule takes effect.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Malware in a compromised qube can keep network access the user just revoked in dom0, over connections it opened before and keeps sending on." WITH "Malware in a compromised qube can keep sending on connections it opened before the user revoked network access in dom0."
- REPLACE "Reproduced on bare-metal Qubes OS 4.3.2: the existing TCP connection to port 18080 still carried data and ping still got replies. A new connection to the same port was refused." WITH "A new TCP connection to port 18080 was refused."
- REPLACE "The existing TCP connection and ping stop, as new connections do." WITH "The existing TCP connection and ping stop."
- REPLACE "The forward chain accepts established connections before the per-qube rules, so the agent must delete those entries." WITH "The agent must delete these entries because established connections bypass the per-qube rules."

### Reader

1. A qube can keep using established TCP and ICMP connections after the user adds firewall rules blocking them. The firewall agent fails to remove the corresponding connection tracking entries.

2. Users who tighten a qube's firewall rules can still have traffic leaving that qube over existing connections. Malware in a compromised qube can continue sending data despite the new restrictions.

3. The linked PR compares port numbers numerically and deletes matching connection tracking entries for protocols without destination ports, including ICMP.

4. String comparisons give incorrect results for some port ranges. Established connections bypass the per-qube rules, so the agent must remove their tracking entries for the new restrictions to take effect.

5. I'd check that the fix stops both existing flows, preserves unrelated allowed connections, and handles port range endpoints correctly.

6. I would have skimmed these sentences:
   - “A new TCP connection to port 18080 was refused.”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Stock firewall qube on bare-metal Qubes OS 4.3.2” to check the observed behavior and follow the proof link for the result with the fix.
