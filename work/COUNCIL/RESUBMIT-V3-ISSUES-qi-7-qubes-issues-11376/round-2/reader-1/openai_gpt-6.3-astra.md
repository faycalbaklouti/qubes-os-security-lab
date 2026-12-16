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
