1. Tightening a qube's firewall rules doesn't always stop existing connections. The fix makes conntrack cleanup follow the same rules as nftables for port ranges and protocols without ports.

2. A compromised qube can keep communicating over an established connection after the user blocks its destination port range or protocol. This affects users relying on firewall changes to cut off existing traffic.

3. It compares port numbers numerically, evaluates portless connections against the applicable rules, and matches ICMP types. It uses the original destination and deletes matching conntrack entries by ICMP type or protocol number where appropriate.

4. The forward chain accepts established traffic before evaluating per-qube rules. Removing newly blocked connections from conntrack is therefore necessary. Why the original destination matters isn't stated.

5. I'd check that cleanup removes only connections the new rules block, especially with overlapping rules, ICMPv6 and translated destinations. Does deleting by protocol number leave other qubes' connections intact? Were GRE and ESP tested?

6. I would have skimmed these sentences:

   > On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`.

   > The first commit records the ICMP type alongside the port without changing behaviour.

   > The next two fix the bug and add tests, respectively.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.

7. Yes. The opening already tells me the TCP and ping results. I'd open the section to see which other protocols were tested and whether connections that should remain allowed survived the rule change.
