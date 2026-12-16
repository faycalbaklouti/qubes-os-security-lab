# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 29 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When the DNS server of a net qube changes, DNS packets that a client qube sends from an already open UDP socket keep going to the old server. The same thing happens when the DNS server is removed and the net qube should drop DNS. This affects any qube that keeps one DNS socket or TCP/53 connection open across a DNS change, such as the change NetworkManager makes when the network changes." WITH "When a net qube changes DNS servers, client queries on existing UDP sockets or TCP/53 connections still go to the old server. This also happens when NetworkManager changes DNS on a network switch or when removing the server should make the net qube drop DNS."
- REPLACE "Run these in dom0. I used a Qubes OS 4.3.2 test install with fedora-44-xfce as the default template." WITH "Run in dom0. I used Qubes OS 4.3.2 with fedora-44-xfce as the default template."
- REPLACE "Step 2 empties resolv.conf in the net qube because qubes-setup-dnat-to-ns prefers resolved's global servers, and in a qube that has a net qube those are the Qubes DNS addresses." WITH "Step 2 empties resolv.conf because qubes-setup-dnat-to-ns prefers resolved's global servers, which here are the Qubes DNS addresses."
- REPLACE "After step 4 there is no connection to 192.0.2.53 in the list and new packets go to 198.51.100.53, and after step 5 the net qube drops them." WITH "After step 4, the entry for 192.0.2.53 disappears and new packets go to 198.51.100.53. After step 5, the net qube drops them."
- REPLACE "After both changes the rule is updated, but the existing conntrack entry still sends the client's packets to the old server 192.0.2.53." WITH "After each change, the rule updates but the existing conntrack entry still sends the client's packets to 192.0.2.53."
- REPLACE "I think the cause is that qubes-setup-dnat-to-ns loads the new chain but leaves the existing conntrack entries alone:" WITH "I suspect qubes-setup-dnat-to-ns loads the new chain without clearing existing conntrack entries:"
- REPLACE "Nothing answered at 192.0.2.53 in my run, so the entry stays unreplied. Its reply direction shows where the packets go." WITH "In my run, 192.0.2.53 never answered, so the entry stayed unreplied. Its reply direction shows the destination."
- REPLACE "The test record of the fix PR shows them arriving. It used stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 with the released 4.3.48 package." WITH "The fix PR confirmed delivery using stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 with the released 4.3.48 package."
- REPLACE "I didn't test IPv6 DNS servers or a DNS change made by NetworkManager itself, because the steps use resolvectl." WITH "I used resolvectl and didn't test IPv6 DNS servers or changes made by NetworkManager."
- REPLACE "After step 5 the rule is the following, and conntrack still lists the same entry to 192.0.2.53:" WITH "After step 5, conntrack still lists the same entry to 192.0.2.53:"

### Reader

1. A net qube can keep forwarding DNS queries to its previous server after switching servers or disabling DNS. The forwarding rules update, but existing connections retain their old destination.

2. Clients that reuse UDP sockets or keep TCP/53 connections open can send queries to a DNS server the user no longer wants them to use. Clients that open a new socket for each query get the updated rules.

3. QubesOS/qubes-core-agent-linux#711 deletes port-53 conntrack entries for the Qubes DNS addresses after a DNS change.

4. Replacing the forwarding rules leaves existing NAT mappings intact. Deleting the affected entries makes subsequent packets subject to the new rules.

5. I'd check whether the fix leaves unrelated DNS traffic alone, what happens to established TCP connections, and whether a real NetworkManager switch triggers the cleanup. The summary claims the latter happens, but the reporter explicitly says they didn't test it. I'd also ask about IPv6 coverage.

6. I would have skimmed these sentences:

   - “Upstream main has the same code.”
   - “Step 2 empties resolv.conf because qubes-setup-dnat-to-ns prefers resolved's global servers, which here are the Qubes DNS addresses.”
   - “Afterwards, remove the two qubes.”
   - “Its reply direction shows the destination.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section here. I'd open “Rule and conntrack after steps 4 and 5” to compare the updated rules with the stale mapping. I'd look for the before and after delivery results in the linked fix PR before merging.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the old DNS server" WITH "the old server"

### Reader

1. A net qube continues sending DNS queries to the previous server after its DNS configuration changes. The problem affects queries sent through a socket that was already open.

2. Users whose net qube switches DNS servers may still have queries sent to the old server through an existing socket.

3. Not stated.

4. Not stated.

5. Does the problem persist until the socket closes? Do newly opened sockets use the new server immediately? I’d want a reproduction that distinguishes the two cases.

6. None.

7. Yes. I’d look for evidence showing which server receives queries from the same socket before and after the DNS change.
