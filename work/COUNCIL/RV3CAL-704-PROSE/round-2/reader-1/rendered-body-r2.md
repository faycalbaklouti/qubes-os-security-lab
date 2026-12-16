When a user tightens firewall rules, a compromised qube that controls its own traffic can keep using connections its net qube should block: those to a newly blocked port range or without a port (ICMP, GRE or ESP). I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`. Ping still got replies after `drop proto=icmp`. Both stopped with the fix.

The forward chain accepts established traffic before per-qube rules, so qubes-firewall must delete newly blocked connections from conntrack. It compares port ranges as strings, putting 18080 outside 2000-20000, and skips entries without a destination port.

Compare the bounds as numbers. Check portless entries as nft does: port and DNS rules never match them, and `icmp` also covers ICMPv6. Match ICMP types so dropping type 13 leaves ping running and dropping type 8 stops it. Use the original destination. Delete ICMP entries by type, and entries that conntrack lists as "unknown" by protocol number.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.48 (Fedora 44 firewall qube)]

[collapsed: With this series (Fedora 44 firewall qube)]

Fixes QubesOS/qubes-issues#11321

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
