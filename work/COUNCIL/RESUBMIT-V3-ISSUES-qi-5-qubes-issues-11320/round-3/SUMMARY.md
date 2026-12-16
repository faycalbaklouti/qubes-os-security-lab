# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 36 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 22 s |
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 31 s |

RESULT: blocking (3 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A network qube forwards unsolicited packets arriving from its uplink to interfaces other than `vif` interfaces. The issue is classified as a medium-priority bug.

2. Unsolicited incoming traffic is forwarded to non-`vif` interfaces. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which interfaces and configurations are affected? Can the packets reach a destination that should be isolated? Does the fix preserve legitimate forwarding and established connections?

6. None. I read the entire title.

7. Yes. I’d want to see which interfaces received the packets before and after the fix, and whether legitimate traffic still passes. No testing section is visible in the supplied text.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Qubes firewall of a net qube lets new, unsolicited packets from its uplink out of any interface that doesn't lead to a downstream qube." WITH "The Qubes firewall lets a net qube forward new, unsolicited uplink packets through any non-vif interface."
- REPLACE "Examples include a VPN tunnel, a container bridge or a second network card." WITH "A VPN tunnel is one example."
- REPLACE "Run these in dom0, with sys-net as the net qube of sys-firewall." WITH "Run in dom0 with sys-net as sys-firewall's net qube."
- REPLACE "Cause: the `qubes-firewall` table drops forwarded packets by default, but it exempts packets that don't arrive on a vif interface. The `qubes` table accepts them by default, so nothing stops these packets." WITH "Cause: `qubes-firewall` drops forwarded packets by default but exempts those arriving on non-vif interfaces. `qubes` accepts them by default."
- REPLACE "Proof (a run of these steps on stock packages, 14 Dec 2026):" WITH "Proof (stock packages, 14 Dec 2026):"
- REPLACE "Nothing behind the dummy interface replies, so check the counter." WITH "Check the counter because the dummy interface has no responder."

### Reader

1. A net qube can send unsolicited packets through a firewall qube to a network behind a non-vif interface, such as a VPN tunnel. The report demonstrates this with a dummy interface on Qubes OS 4.3.2.

2. Users running a firewall qube with a VPN tunnel or another non-vif interface may expose the network behind it to their upstream net qube. All three test packets reached the dummy interface. The report doesn’t demonstrate delivery to a real VPN peer.

3. Not stated. The issue links to qubes-core-agent-linux#705 but doesn’t describe the proposed fix.

4. Not stated. It does explain that a fix must preserve container bridges and NetworkManager shared hotspots.

5. I’d check whether the fix blocks unsolicited traffic from the uplink while allowing established connections to receive replies. I’d also check the results with a real VPN tunnel, a container bridge and a NetworkManager shared hotspot.

6. I skimmed the longer reproduction commands and would have skipped these sentences:
   > A VPN tunnel is one example.

   > Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.

7. There’s no “Testing and verification” section. I wouldn’t open “Decisive lines from the run” on the first pass because the visible counter already establishes the reported result. I’d look for the before-and-after tests in the linked PR before merging.
