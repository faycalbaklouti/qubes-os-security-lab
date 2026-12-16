1. This fixes a privacy leak between workstations sharing a Whonix-Gateway. Onion-grater currently forwards Tor’s onion service events to every subscriber. The patch filters those events using each control connection’s own commands.

2. With the Bisq, Cwtch, Haveno or OnionShare profile enabled, a compromised workstation can learn which onion services other workstations publish or look up. The default profile is unaffected.

3. Remote clients receive upload events only for services they added and lookup events only for addresses Tor accepted them fetching. Failure events go to the relevant client based on the reason. Loopback clients and `--complain` retain their existing behavior.

4. Tor broadcasts these events without identifying which connection initiated a lookup. Tracking commands per session avoids shared state, locking and new configuration. The shipped applications appear to need only their own results.

5. I’d check three things before merging:
   - Can dropping events before Tor’s reply cause a supported application to miss a result it needs?
   - How long does a session retain permission to receive events for an address, and should that permission survive `SIGNAL NEWNYM`?
   - Do the tests cover both legitimate event delivery and suppression of unrelated events, including ambiguous failures?

6. I skimmed these sentences:
   - “That breaks the isolation between workstations that share a gateway.”
   - “The reason determines who gets `FAILED`.”
   - “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on a real Whonix 18 gateway with two workstations, with nothing checked by hand.”

7. Yes. I’d want to see whether the two-workstation test demonstrates that the leak stops while legitimate clients still receive their events. I’d also look for evidence supporting the assumption about event ordering, since the author explicitly asks for a decision on it.
