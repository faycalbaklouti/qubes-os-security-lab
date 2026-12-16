1. A compromised qube can keep using network connections after the user blocks them in dom0. The firewall agent fails to remove some established connections because it compares port numbers as strings and skips protocols without destination ports.

2. Users who tighten firewall rules on Qubes OS 4.3.2 can still have traffic flowing over existing TCP connections and ongoing pings, even though the new rules block new connections.

3. Not stated. The report identifies the two causes and links to fix PR #704, but doesn't describe the implementation.

4. The firewall accepts established connections before evaluating per-qube rules, so the agent must remove matching conntrack entries for new restrictions to take effect immediately.

5. I'd check that the fix stops both existing flows, preserves unrelated connections, and handles port-range boundaries correctly. I'd also check that ICMP rules with specific types don't remove unrelated ICMP traffic.

6. I would have skimmed these sentences:
   - “The same code is on `main`.”
   - “The full log and the run with the fix are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md).”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Stock firewall qube on bare-metal Qubes OS 4.3.2” to check the original observations, then follow the proof link for the results with the fix.
