1. Tightening firewall rules can leave existing connections open because qubes-firewall misreads port ranges and skips protocols without ports. The patch makes conntrack cleanup follow the same matching rules as nftables.

2. Users who tighten a qube’s firewall rules can still receive traffic from that qube at destinations they just blocked. A compromised qube can keep an existing TCP connection open or continue sending ICMP traffic despite the new rules.

3. The patch compares port bounds numerically, handles protocols without ports, matches ICMP types and ICMPv6, and uses the original destination. It also selects conntrack entries for deletion by ICMP type or protocol number where appropriate.

4. The forward chain accepts established traffic before consulting per-qube rules. The firewall therefore has to remove newly blocked connections from conntrack without disrupting connections the new rules still allow.

5. I’d check that deleting an ICMP entry leaves other permitted types and other qubes’ traffic alone. I’d also check how the original destination is handled with NAT, and whether the tests cover IPv6, GRE and ESP as well as TCP and ping.

6. I skimmed these sentences:
   - “I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.”

7. Yes. The visible examples establish the TCP and ping failures, but the patch covers more protocols and changes which entries get deleted. I’d want to see which cases were tested and whether permitted connections survived.
