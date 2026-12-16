1. A qube can keep using an existing network connection after the user adds a firewall rule blocking it. The firewall agent misses some TCP ports in ranges and skips ICMP when clearing connection tracking entries.

2. Users who tighten firewall rules on a running qube can leave malware with network access they intended to revoke. Existing TCP connections can still carry data, and ongoing pings can still get replies.

3. QubesOS/qubes-core-agent-linux#704 compares ports numerically and deletes matching connection tracking entries for ICMP and other protocols without destination ports.

4. The firewall accepts established connections before checking per-qube rules. The agent therefore has to remove the corresponding connection tracking entries for the new rules to take effect immediately.

5. I'd check that both reproductions stop passing traffic after the fix, that ports at either end of the range are handled correctly, and that unrelated connections remain open. I'd also check how the fix handles rules restricted to a particular ICMP type.

6. I would have skimmed these sentences:

   > The existing TCP connection to port 18080 still carried data and ping still got replies.

   > The server still receives data on the old connection and ping still gets replies.

   > Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section in the rendered text. I'd open “Stock firewall qube on bare-metal Qubes OS 4.3.2” to see the observed failure and follow the proof link to check the result with the fix.
