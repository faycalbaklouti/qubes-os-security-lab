1. This changes how the Qubes firewall matches IPv6 packets by protocol. It’s marked as a low-priority security fix.

2. Not stated.

3. It uses `meta l4proto` to match the transport protocol in IPv6 firewall rules.

4. Not stated.

5. I’d check whether IPv6 extension headers cause the current rules to miss packets, which firewall policies are affected, and whether ordinary IPv6 traffic still matches as intended.

6. None. I read the entire title.

7. Yes. I’d want to see the security impact demonstrated before the fix and the same traffic handled correctly afterward.
