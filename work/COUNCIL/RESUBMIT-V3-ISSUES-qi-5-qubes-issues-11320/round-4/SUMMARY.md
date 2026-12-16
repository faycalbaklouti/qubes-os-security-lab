# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 33 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320/round-4/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Qubes firewall lets a net qube forward new, unsolicited uplink packets through any non-vif interface. A VPN tunnel is one example." WITH "The Qubes firewall lets a net qube forward new, unsolicited uplink packets through any non-vif interface, including a VPN tunnel."
- REPLACE "sys-firewall drops the pings, and the counter stays at 0 packets." WITH "sys-firewall drops the pings. The counter stays at 0."
- REPLACE "The counter on wg_test0 recorded all 3 packets:" WITH "The wg_test0 counter recorded all 3 packets:"
- REPLACE "Check the counter because the dummy interface has no responder." WITH "Use the counter because the dummy interface has no responder."

### Reader

1. An upstream net qube can send unsolicited packets through a firewall qube to a non-vif interface, including a VPN tunnel. The reproducer uses a dummy interface and shows all three test packets reaching postrouting.

2. Users whose firewall or VPN qube routes traffic through a non-vif interface can have unsolicited traffic forwarded there from their upstream net qube. Downstream vif interfaces remain filtered.

3. The linked PR changes the `qubes` table to drop unsolicited forwarding from uplinks by default.

4. `qubes-firewall` exempts traffic arriving on non-vif interfaces, and the `qubes` table currently accepts it. The fix needs to preserve container bridges and NetworkManager shared hotspots.

5. I'd check that the fix blocks the reproducer while allowing established replies, ordinary VPN traffic, container networking and shared hotspots. I'd also want to see whether the behavior was reproduced with a real VPN tunnel.

6. “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines from the run” to check the test setup, although the visible counter already establishes the reported forwarding behavior.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A net qube forwards unsolicited packets arriving from its uplink to interfaces other than `vif` interfaces. The title identifies a forwarding bug but doesn't say which network configurations expose it.

2. Unsolicited inbound packets reach non-`vif` interfaces. Who is affected: not stated.

3. Not stated.

4. Not stated.

5. Which non-`vif` interfaces are affected in practice? What traffic should be blocked, and how would the fix preserve legitimate forwarding and replies to established connections?

6. None. I read the whole title.

7. Yes. I'd want to see the network configuration and packet traces showing where unsolicited traffic goes before and after the fix. No testing section is visible in the supplied text.
