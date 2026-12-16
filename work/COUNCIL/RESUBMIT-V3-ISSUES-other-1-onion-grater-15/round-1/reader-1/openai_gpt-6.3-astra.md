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
