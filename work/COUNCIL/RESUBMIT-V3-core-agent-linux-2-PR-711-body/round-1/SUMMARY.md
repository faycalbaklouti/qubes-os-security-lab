# Council RESUBMIT-V3-core-agent-linux-2-PR-711-body, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 32 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 37 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-2-PR-711-body/round-1/cut-body-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a net qube switches to another DNS server, its client qubes keep sending DNS queries to the old server." WITH "Client qubes keep querying the old DNS server after their net qube switches servers."
- REPLACE "It also happens when the net qube is left with no DNS server: old sockets still reach the old one." WITH "Old sockets still reach the old server even when the net qube has no DNS server."
- REPLACE "NAT rules apply only to new connections. Replacing the `dnat-dns` rules therefore leaves the existing conntrack entries on their old mapping." WITH "NAT rules apply only to new connections, so existing conntrack entries keep their old mapping when `dnat-dns` rules change."
- REPLACE "After the new rules are loaded, this deletes the UDP and TCP port 53 conntrack entries for the Qubes DNS addresses." WITH "After loading the new rules, the script deletes UDP and TCP port 53 conntrack entries for the Qubes DNS addresses."
- REPLACE "Deleting them before the load would let a new query recreate the old mapping." WITH "Deleting them earlier would let a new query recreate the old mapping."
- REPLACE "nft now runs as a child process instead of replacing the script, so the deletion can run after it." WITH "The script now runs `nft` as a child so it can delete the entries afterward."
- REPLACE "conntrack's output and exit status are ignored, as conntrack_drop() in qubesagent/firewall.py does. As a result, a failing conntrack is not reported, and the script still exits 0 with the new rules loaded." WITH "Like `conntrack_drop()` in `qubesagent/firewall.py`, the script ignores conntrack output and exit status. If conntrack fails, the script reports no error and exits 0 with the new rules loaded."
- REPLACE "With the released 4.3.48 package and with a control build of v4.3.48, an open UDP socket to the primary Qubes DNS address kept reaching OLD after the switch to NEW." WITH "On both the released 4.3.48 package and the v4.3.48 control build, an open UDP socket to the primary Qubes DNS address kept reaching OLD after the switch to NEW."
- REPLACE "With this commit it moved to NEW, got nothing once the net qube had no DNS server, and an open TCP connection to port 53 was reset." WITH "With this commit the socket reached NEW and got no replies with DNS unset. An open TCP connection to port 53 was reset."
- REPLACE "New sockets, other traffic, the exit status and `./run-tests` were unchanged, and I got the same result with NetworkManager as the trigger and on a Debian 13 net qube." WITH "New sockets, other traffic, exit status and `./run-tests` were unchanged. Results matched with NetworkManager triggering the change and on a Debian 13 net qube."

### Reader

1. This fixes stale DNS forwarding when a net qube changes or removes its DNS servers. Existing connections retain their old NAT mappings, so updating the forwarding rules alone doesn't redirect their queries.

2. Client qubes that reuse a UDP socket or TCP connection to either Qubes DNS address can keep sending queries to the old server, even after the net qube has removed all DNS servers.

3. The script loads the new rules, then deletes the matching UDP and TCP port 53 conntrack entries. It runs `nft` as a child so it can perform that cleanup afterward.

4. Deleting the entries before installing the new rules would let a query recreate the stale mapping. Ignoring conntrack failures follows the existing firewall code's precedent, though the text doesn't explain why silent failure is acceptable here.

5. I'd check whether an established TCP connection can still reach the old server after its conntrack entry is deleted, whether unrelated DNS traffic is preserved, and whether an `nft` failure still propagates to the caller. I'd also ask why a failed cleanup should go unreported when it leaves the original problem in place.

6. I would have skimmed these two sentences:

   > Like `conntrack_drop()` in `qubesagent/firewall.py`, the script ignores conntrack output and exit status.

   > Written with AI assistance: AI models found the bug in an automated audit, wrote the patch and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.

7. Yes. I'd want to see whether the tests reused the same UDP socket and an established TCP connection across server changes, especially when the last DNS server was removed. Fresh connections wouldn't demonstrate the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-2-PR-711-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about DNS connection tracking when a qube switches DNS servers. The change clears existing DNS connection tracking entries on that switch.

2. Not stated.

3. It deletes DNS conntrack entries when the DNS servers change.

4. Not stated.

5. What user-visible failure do stale entries cause? Which entries get deleted, and could that disrupt DNS traffic for other qubes? I'd check that queries reach the new servers after the switch.

6. None. Only the title was visible.

7. Yes. I'd want to see the failure before the change and successful DNS resolution afterward. No “Testing and verification” section was visible.
