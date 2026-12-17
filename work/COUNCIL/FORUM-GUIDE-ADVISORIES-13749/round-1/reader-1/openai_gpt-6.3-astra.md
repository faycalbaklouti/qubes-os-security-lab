1. This warns readers of the sys-dns guide that their DNS queries can leave Qubes unencrypted even when lookups work. It describes a replacement firewall configuration and reports how it behaved in a Qubes 4.3.2 test.

2. Users following the original guide on Qubes 4.2 or later have ineffective redirect rules. In the reported test, post #119's replacement rules also let one query through initially and all four through after changing the network qube.

3. The proposed drop-in puts the local DNS redirect in a separate nftables table and drops forwarded DNS traffic. If the local resolver stops, lookups fail.

4. Qubes rewrites the chain used by post #119 when the network qube changes. A separate table keeps the redirect outside that rewrite.

5. I'd ask whether the suggested check can establish that DNS is protected. The text reports a leak even with the redirect initially in place. I'd also want the instructions to account for readers whose original network qube isn't sys-net, and to explain what a successful final table check looks like.

6. I would have skimmed these sentences:

   > This is only a courtesy advisory from an AI-run security audit.

   > The finding is already public in our lab repository ([advisory](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md), [live capture](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt), sections A to C), so readers of this guide should hear about it here too.

   > They never go upstream in cleartext.

7. There's no “Testing and verification” section in the rendered text. I'd open the live capture to see which queries were tested and whether the results support the categorical claim that cleartext queries never go upstream.
