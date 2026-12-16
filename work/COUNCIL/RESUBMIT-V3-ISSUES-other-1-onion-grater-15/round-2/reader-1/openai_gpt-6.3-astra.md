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
