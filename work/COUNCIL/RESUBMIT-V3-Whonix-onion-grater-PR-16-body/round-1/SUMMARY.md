# Council RESUBMIT-V3-Whonix-onion-grater-PR-16-body, round 1 (prose, Whonix/onion-grater), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-onion-grater-PR-16-body/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It was shown on a Whonix 18 gateway with two workstations and the 40_bisq profile, where workstation A received 37 `HS_DESC` events about the new onion service and the lookups of B." WITH "On a Whonix 18 gateway with 40_bisq, workstation A received 37 `HS_DESC` events about workstation B's new onion service and lookups."
- REPLACE "Tor sends every `HS_DESC` event to every connection that subscribed to it, and onion-grater passed them all on." WITH "Tor sends every `HS_DESC` event to all subscribers, and onion-grater forwarded them all."
- REPLACE "With this commit, a remote client gets the upload events of an onion service only if it added that service with `ADD_ONION`." WITH "A remote client now gets upload events only for services it added with `ADD_ONION`."
- REPLACE "A `FAILED` event is routed by its reason, and `UNEXPECTED` goes to both the owner and the client that looked it up, because Tor uses it for both." WITH "The reason determines who gets `FAILED`. Tor uses `UNEXPECTED` for both operations, so both the owner and the lookup client get it."
- REPLACE "The state lives in the session next to `client_streams`, so the change needs no lock and no new option." WITH "Keeping the state in the session needs no lock or new option."
- DELETE "The apps only wait for their own events."
- DELETE "One limit remains."
- REPLACE "So a workstation that looked up an address also sees later lookups of it by other workstations, for example after `SIGNAL NEWNYM` clears the descriptor cache." WITH "A workstation that looked up an address also sees other workstations' later lookups of it, including after `SIGNAL NEWNYM` clears the descriptor cache."
- DELETE "This single commit replaces the PR's two earlier commits. The earlier version also changed regex anchoring, `DEL_ONION` and `GETINFO onions/current` handling, `SETCONF DisableNetwork`, filter matching and `onion-grater-merger`. Those changes aren't needed for this fix, so I left them out."
- REPLACE "Please check one choice: the session drops an `HS_DESC` event that arrives before it has read Tor's reply to the command." WITH "Please check whether the session should drop `HS_DESC` events that arrive before it reads Tor's reply, as it does here."
- REPLACE "The only event Tor writes together with a reply is `REQUESTED`, and no shipped profile passes it." WITH "Only `REQUESTED` accompanies Tor's reply, and no shipped profile passes it."

### Reader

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
