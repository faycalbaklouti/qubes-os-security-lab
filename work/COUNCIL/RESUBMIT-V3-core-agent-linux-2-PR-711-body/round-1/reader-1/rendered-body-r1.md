Client qubes keep querying the old DNS server after their net qube switches servers. This affects any UDP socket or TCP connection that already sent to a Qubes DNS address (10.139.1.1 or 10.139.1.2). Old sockets still reach the old server even when the net qube has no DNS server. NAT rules apply only to new connections, so existing conntrack entries keep their old mapping when `dnat-dns` rules change.

After loading the new rules, the script deletes UDP and TCP port 53 conntrack entries for the Qubes DNS addresses. Deleting them earlier would let a new query recreate the old mapping. The script now runs `nft` as a child so it can delete the entries afterward. Like `conntrack_drop()` in `qubesagent/firewall.py`, the script ignores conntrack output and exit status. If conntrack fails, the script reports no error and exits 0 with the new rules loaded.

[collapsed: Testing and verification]

[collapsed: Released package: queries OLD / NEW per phase (DNS = OLD, OLD+NEW, NEW, none)]

[collapsed: With this commit]

[collapsed: Control build of v4.3.48]

Fixes QubesOS/qubes-issues#11376

Written with AI assistance: AI models found the bug in an automated audit, wrote the patch and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
