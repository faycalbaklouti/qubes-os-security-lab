# Council RESUBMIT-V3-ISSUES-other-1-onion-grater-15, round 2 (prose, Whonix/onion-grater), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 71 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-onion-grater-15/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This needs an opt-in profile that allows HS_DESC events: 40_bisq, 40_cwtch, 40_haveno or 40_onionshare. The default profile doesn't allow them." WITH "Four opt-in profiles allow HS_DESC events: 40_bisq, 40_cwtch, 40_haveno and 40_onionshare. The default doesn't."
- DELETE "I showed this on Qubes-Whonix 18 (Qubes OS 4.3.2) with the template's own onion-grater 3:14.4-1 and 40_bisq."
- REPLACE "A gets the upload events that carry the new onion address of B, and the `RECEIVED` event for the lookup of B." WITH "A gets upload events containing B's new onion address and the `RECEIVED` event for B's lookup."
- REPLACE "A also gets the `RECEIVED` event when B merely visits an onion site over SOCKS." WITH "A also gets `RECEIVED` when B visits an onion site over SOCKS."
- REPLACE "I didn't test Bisq 2, Haveno, Cwtch or OnionShare themselves. The test clients sent the same control commands." WITH "I tested the same control commands, not Bisq 2, Haveno, Cwtch or OnionShare themselves."
- REPLACE "The `RECEIVED` line for duckduckgogg42... is also in the list of A, in `run2/traces/shipped-bisq.txt` on the proof page." WITH "A's `RECEIVED` line for duckduckgogg42... is in `run2/traces/shipped-bisq.txt` on the proof page."

### Reader

1. A compromised workstation can learn which onion services other workstations publish or visit through a shared Tor gateway. Four optional onion-grater profiles allow this disclosure. The default profile doesn't.

2. On a shared gateway with one of those profiles enabled, a workstation with control port access can receive other workstations' onion addresses without their users noticing. This includes lookups made through SOCKS.

3. PR #16 restricts the HS_DESC events each remote client receives to its own onion services and lookups.

4. The existing event filter checks whether a client may receive that event type, but not whose activity caused it. The report points to an existing precedent for filtering stream events by client in tor-browser-mode.

5. How does the fix attribute events to individual clients, particularly for SOCKS lookups and simultaneous lookups of the same address? I'd also check that applications using all four profiles still receive the events they need.

6. I'd have skimmed these sentences:
   - "This breaks isolation between workstations sharing a gateway such as sys-whonix on Qubes-Whonix."
   - "The other workstations' users see nothing."
   - "Written with AI assistance: the AI found the bug, ran the tests on Qubes-Whonix 18 and wrote this text."
   - "No person re-ran the steps by hand."

7. Yes. I'd want to see whether the tests cover both control port and SOCKS lookups, and whether the fix preserves delivery of a client's own events while excluding other clients' events.
