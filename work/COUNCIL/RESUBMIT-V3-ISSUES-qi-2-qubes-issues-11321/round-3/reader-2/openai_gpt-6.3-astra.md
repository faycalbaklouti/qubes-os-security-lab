1. A qube can keep using established TCP and ICMP connections after the user adds firewall rules blocking them. The firewall agent fails to remove the corresponding connection tracking entries.

2. Users who tighten a qube's firewall rules can still have traffic leaving that qube over existing connections. Malware in a compromised qube can continue sending data despite the new restrictions.

3. The linked PR compares port numbers numerically and deletes matching connection tracking entries for protocols without destination ports, including ICMP.

4. String comparisons give incorrect results for some port ranges. Established connections bypass the per-qube rules, so the agent must remove their tracking entries for the new restrictions to take effect.

5. I'd check that the fix stops both existing flows, preserves unrelated allowed connections, and handles port range endpoints correctly.

6. I would have skimmed these sentences:
   - “A new TCP connection to port 18080 was refused.”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Stock firewall qube on bare-metal Qubes OS 4.3.2” to check the observed behavior and follow the proof link for the result with the fix.
