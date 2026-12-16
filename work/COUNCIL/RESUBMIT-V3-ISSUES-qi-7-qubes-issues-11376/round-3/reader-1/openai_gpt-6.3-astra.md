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
