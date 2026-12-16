# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376/round-3/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a net qube changes DNS servers, client queries on existing UDP sockets or TCP/53 connections still go to the old server. This also happens when the server is removed and the net qube should drop DNS." WITH "Client queries on existing UDP sockets or TCP/53 connections still reach the old DNS server after a net qube switches servers or removes the server to drop DNS."
- REPLACE "Programs that open a new socket for each query get the new rule." WITH "Queries on new sockets follow the new rule."
- REPLACE "I used Qubes OS 4.3.2 with fedora-44-xfce as the default template." WITH "Tested on Qubes OS 4.3.2 with fedora-44-xfce as the default template."
- REPLACE "After each change, the rule updates but the existing conntrack entry still sends the client's packets to 192.0.2.53." WITH "After both changes, the rule updates but conntrack still sends the client's packets to 192.0.2.53."
- REPLACE "The test record of the fix PR shows the packets arriving, with stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 and the released 4.3.48 package." WITH "The fix PR confirms delivery using stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 with the released 4.3.48 package."
- REPLACE "The old server kept receiving the client's UDP queries, 21 after the switch and 20 in drop mode." WITH "The old server received 21 client UDP queries after the switch and 20 in drop mode."
- REPLACE "I used resolvectl and didn't test IPv6 DNS servers or changes made by NetworkManager." WITH "I didn't test IPv6 DNS servers or changes made by NetworkManager."

### Reader

1. A net qube can change or disable its DNS server while existing client connections continue sending queries to the old server. The DNS rules update, but existing connections retain their old NAT mappings.

2. Clients that reuse a UDP socket or keep a TCP/53 connection open can send DNS queries to a server the net qube no longer intends to use, even when it should drop DNS traffic entirely. New sockets follow the updated rules.

3. QubesOS/qubes-core-agent-linux#711 deletes port-53 conntrack entries for the Qubes DNS addresses after a DNS change.

4. Updating the NAT rules alone leaves existing mappings intact. Removing the affected entries lets subsequent packets encounter the new rules.

5. I'd check that the fix covers both UDP and TCP, leaves unrelated connections alone, and works when NetworkManager changes the DNS servers. I'd also check what happens to an established TCP connection when its mapping disappears.

6. I would have skimmed these sentences:
   - “Upstream main has the same code.”
   - “Step 2 empties resolv.conf because qubes-setup-dnat-to-ns prefers resolved's global servers, which here are the Qubes DNS addresses.”
   - “Its reply direction shows the destination.”
   - “The steps, script and full log of this run are on the [proof page](PROOF_URL).”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section in the visible issue. I'd open “Rule and conntrack after steps 4 and 5” to compare the updated rules with the retained mapping. Before merging the linked PR, I'd want to see its before-and-after delivery results for both protocols.
