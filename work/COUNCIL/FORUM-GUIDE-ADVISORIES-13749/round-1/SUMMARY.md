# Council FORUM-GUIDE-ADVISORIES-13749, round 1 (reply, forum.qubes-os.org/t/13749), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut FORUM-13749.r1.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 38 s |
| reader FORUM-13749.r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## FORUM-13749.r1.md

Cut text: `/srv/lanes/council/FORUM-GUIDE-ADVISORIES-13749/round-1/cut-FORUM-13749.r1.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This is only a courtesy advisory. It comes from an AI-run security audit, and no human reviewed it." WITH "This is only a courtesy advisory from an AI-run security audit. No human reviewed it."
- REPLACE "so it seemed better that people following this guide hear about it here too." WITH "so readers of this guide should hear about it here too."
- REPLACE "In our test on Qubes 4.3.2, all 4 test queries" WITH "In our Qubes 4.3.2 test, all 4 queries"
- REPLACE "Post #119's nftables version fixes that at first, and only the query sent straight to <public-ip> got out (1 of 4)." WITH "With post #119's nftables rules, initially only the direct query to <public-ip> leaked (1 of 4)."
- REPLACE "Then sys-dns's net qube was set to none and back to sys-net. After that, Qubes had rewritten the `dnat-dns` chain to `dnat to 10.139.1.1`, and all 4 queries went out in cleartext again." WITH "After switching sys-dns's net qube to none and back to sys-net, Qubes rewrote the `dnat-dns` chain to `dnat to 10.139.1.1`. All 4 queries went out in cleartext again."
- REPLACE "Lookups keep working in both cases, so nothing looks wrong." WITH "Lookups still work, hiding the leak."
- REPLACE "To check your setup, run this in dom0:" WITH "To check, run in dom0:"
- REPLACE "With the first post or post #119, any other address, such as `dnat to 10.139.1.1`, means your queries go out in cleartext." WITH "With either setup, any other address means your queries go out in cleartext."
- REPLACE "If you use post #119, run the check again after setting sys-dns's net qube to none and back. This cuts sys-dns's network for a moment:" WITH "For post #119, repeat the check after these commands, which briefly disconnect sys-dns:"
- REPLACE "It keeps the redirect to 127.0.0.1:53 in a table of its own, which Qubes doesn't rewrite, and it drops forwarded DNS." WITH "It keeps the redirect to 127.0.0.1:53 in a separate table that Qubes doesn't rewrite and drops forwarded DNS."
- REPLACE "So a query from a qube behind sys-dns is either answered locally or fails, and it never goes upstream in cleartext." WITH "Queries from qubes behind sys-dns get a local answer or fail. They never go upstream in cleartext."
- REPLACE "To install it, open a terminal in the disposable template of sys-dns (fedora-36-minimal-dns in the first post), or in sys-dns itself if it isn't a disposable." WITH "Open a terminal in sys-dns's disposable template (fedora-36-minimal-dns in the first post), or in sys-dns itself if it isn't disposable."
- REPLACE "The table should now show up from dom0:" WITH "Check the table from dom0:"
- REPLACE "Keep sys-firewall between sys-dns and your app qubes, as the first post does, because per-qube DNS firewall rules only work in a firewall qube behind sys-dns." WITH "Keep sys-firewall between sys-dns and your app qubes, as in the first post. Per-qube DNS rules only work in a firewall qube behind sys-dns."
- REPLACE "The full steps and how to undo them are in" WITH "For full steps and rollback, see"

### Reader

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
