# Council RESUBMIT-V3-ISSUES-other-1-onion-grater-15, round 1 (prose, Whonix/onion-grater), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-onion-grater-15/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised workstation that can send commands to the gateway's control port can learn the onion services that other workstations on the same gateway publish, and the onion addresses they look up." WITH "A compromised workstation with command access to the gateway's control port can learn which onion services other workstations on that gateway publish and which onion addresses they look up."
- REPLACE "With one of those profiles enabled, the workstation subscribes to HS_DESC, and onion-grater passes it the events for every onion service and lookup on the gateway's Tor." WITH "Once the workstation subscribes to HS_DESC, onion-grater forwards events for every onion service and lookup on the gateway's Tor."
- REPLACE "That crosses the separation between workstations that share a gateway, such as sys-whonix on Qubes-Whonix." WITH "This breaks isolation between workstations sharing a gateway such as sys-whonix on Qubes-Whonix."
- DELETE "I showed this on Qubes-Whonix 18 (Qubes OS 4.3.2) with the template's own onion-grater 3:14.4-1 and 40_bisq."
- REPLACE "A gets no events about the onion service or the lookup of B." WITH "A gets no events about B's onion service or lookup."
- REPLACE "A gets the upload events for the new onion service of B, with its address, and the `RECEIVED` event for the lookup of B." WITH "A gets upload events with B's new onion service address and the `RECEIVED` event for B's lookup."
- REPLACE "The same happens when B only visits an onion site over SOCKS. A gets the `RECEIVED` event for that site." WITH "A also gets the `RECEIVED` event when B merely visits an onion site over SOCKS."
- REPLACE "It doesn't check whose service or lookup the event is about." WITH "It doesn't check whose service or lookup triggered it."
- REPLACE "Until it's merged, don't enable these profiles on a gateway that serves more than one workstation." WITH "Until it's merged, don't enable these profiles on a shared gateway."
- REPLACE "I didn't test real Bisq 2, Haveno, Cwtch or OnionShare applications, but the test clients send the same control commands." WITH "I didn't test Bisq 2, Haveno, Cwtch or OnionShare themselves. The test clients sent the same control commands."
- REPLACE "I also didn't test a normal sys-net/sys-firewall uplink, because the gateway reached its Tor relays through a SOCKS forward." WITH "The gateway reached Tor relays through a SOCKS forward, so I didn't test a normal sys-net/sys-firewall uplink."

### Reader

1. A workstation can learn which onion services other workstations publish or visit when they share a Whonix gateway. The report identifies four opt-in profiles that allow this and points to a fix in PR #16.

2. A compromised workstation with control port access can receive other workstations’ onion service addresses and lookup events without their users noticing. This affects shared gateways using `40_bisq`, `40_cwtch`, `40_haveno` or `40_onionshare`. The default profile is unaffected.

3. PR #16 limits the `HS_DESC` events a remote client receives to its own onion services and lookups.

4. The existing filter checks whether a client may receive that event type but ignores which client triggered the event. The report points to an existing precedent for filtering stream events by client in tor-browser-mode.

5. How does the fix attribute lookups made over SOCKS to the correct client? What happens when two clients look up the same address? I'd also check that all four profiles still receive the events their applications need.

6. I would have skimmed these sentences:
   - “This breaks isolation between workstations sharing a gateway such as sys-whonix on Qubes-Whonix.”
   - “The tests and the proof are in that PR.”
   - “Written with AI assistance: the AI found the bug, ran the tests on Qubes-Whonix 18 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. Yes. I'd want to see the evidence for the ordinary SOCKS browsing case. The reproduction steps show an explicit `HSFETCH` command, whereas the report also says that simply visiting an onion site exposes its address.
