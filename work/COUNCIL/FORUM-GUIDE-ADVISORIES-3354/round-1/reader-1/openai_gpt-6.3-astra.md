1. The guide’s firewall settings let DNS queries and pings bypass the VPN when the tunnel drops. The advisory explains how to check whether you’re affected and restrict outgoing traffic to the VPN server.

2. Users who followed the guide and selected “Limit outgoing internet connections to…” may send DNS queries and pings from downstream qubes over their ordinary internet connection in cleartext when the VPN drops.

3. It advises replacing the GUI-generated firewall rules with a single rule allowing the VPN server’s IP address. Users must also replace the server hostname in their VPN settings with that address.

4. The GUI automatically allows DNS and ICMP. Allowing only the server’s IP removes those exceptions, and using the IP directly avoids needing DNS to establish the tunnel.

5. I’d check that the VPN reconnects and downstream DNS and web browsing work after the change. I’d also ask whether the affected-user check should distinguish rules that accept DNS or ICMP from rules that drop them.

6. I would have skimmed these sentences:

   > This is only a courtesy advisory from an AI-run security audit, with no human review.

   > The finding is already public in our lab repository (advisory, live capture, section D), so readers of this guide should hear about it here too.

   > The Firewall rules tab says so too.

7. There’s no “Testing and verification” section. I’d open the linked live capture to check the before-and-after results and whether normal VPN operation was tested.
