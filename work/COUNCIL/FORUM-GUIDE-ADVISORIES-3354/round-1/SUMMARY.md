# Council FORUM-GUIDE-ADVISORIES-3354, round 1 (reply, forum.qubes-os.org/t/3354), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut FORUM-3354.r1.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 31 s |
| reader FORUM-3354.r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## FORUM-3354.r1.md

Cut text: `/srv/lanes/council/FORUM-GUIDE-ADVISORIES-3354/round-1/cut-FORUM-3354.r1.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "and no human has reviewed it." WITH "with no human review."
- REPLACE "so it's better that people who followed this guide also hear about it here." WITH "so readers of this guide should hear about it here too."
- REPLACE "To answer post #19: yes, DNS and ping can leave outside the tunnel." WITH "To answer post #19: yes."
- REPLACE "the settings dialog always adds a rule accepting DNS and a rule accepting ICMP after your addresses." WITH "the dialog always adds rules allowing DNS and ICMP after your addresses."
- REPLACE "If the VPN connection drops, those two rules let DNS queries and pings from the qubes behind the VPN qube go out through sys-net in cleartext." WITH "If the VPN drops, these rules let DNS queries and pings from qubes behind the VPN qube leave through sys-net in cleartext."
- REPLACE "In our test, with a stand-in for the OpenVPN tunnel taken down, 3 of 4 test DNS queries and the ping left sys-net." WITH "When we took down the stand-in OpenVPN tunnel, 3 of 4 test DNS queries and the ping left sys-net."
- REPLACE "To check your setup, run this in dom0, using the name of your VPN qube:" WITH "In dom0, replace `sys-vpn` with your VPN qube's name:"
- REPLACE "If you see `dns` in the SPECIAL TARGET column or `icmp` in the PROTOCOL column, your setup is affected." WITH "You're affected if SPECIAL TARGET shows `dns` or PROTOCOL shows `icmp`."
- REPLACE "This rule also blocks name lookups from the VPN qube, so use the server's IP address. If your VPN connection uses a host name, as the guide's does, change it to that IP address in the VPN settings too." WITH "This blocks name lookups from the VPN qube. Use the server's IP address and replace any host name in the VPN settings, including the guide's, with that address."
- REPLACE "Then shut down the qubes that use the VPN qube, then the VPN qube itself, because `reset` briefly allows everything, and run this in dom0:" WITH "Because `reset` briefly allows everything, shut down the qubes using the VPN qube, then the VPN qube itself. Run in dom0:"
- DELETE "After that, "
- REPLACE "With this rule set, nothing left sys-net in our test when the tunnel was down." WITH "With these rules and the tunnel down, nothing left sys-net in our test."
- REPLACE "The Firewall rules tab will now say the firewall was modified manually, and that's expected." WITH "Expect the Firewall rules tab to report a manual change."
- REPLACE "If you want a second layer inside the VPN qube, see" WITH "For a second layer inside the VPN qube, see"

### Reader

1. The guide’s firewall settings let DNS queries and pings bypass the VPN when the tunnel drops. The advisory explains how to check whether you’re affected and restrict outgoing traffic to the VPN server.

2. Users who followed the guide and selected “Limit outgoing internet connections to…” may send DNS queries and pings from downstream qubes over their ordinary internet connection in cleartext when the VPN drops.

3. It advises replacing the GUI-generated firewall rules with a single rule allowing the VPN server’s IP address. Users must also replace the server hostname in their VPN settings with that address.

4. The GUI automatically allows DNS and ICMP. Allowing only the server’s IP removes those exceptions, and using the IP directly avoids needing DNS to establish the tunnel.

5. I’d check that the VPN reconnects and downstream DNS and web browsing work after the change. I’d also ask whether the affected-user check should distinguish rules that accept DNS or ICMP from rules that drop them.

6. I would have skimmed these sentences:

   > This is only a courtesy advisory from an AI-run security audit, with no human review.

   > The finding is already public in our lab repository (advisory, live capture, section D), so readers of this guide should hear about it here too.

   > The Firewall rules tab says so too.

7. There’s no “Testing and verification” section. I’d open the linked live capture to check the before-and-after results and whether normal VPN operation was tested.
