# Fact sheet: courtesy advisory for Qubes Forum guide #3354

Where it goes: a reply in the forum thread "How to setup OpenVPN + Fedora(AppVM) for OVPN", https://forum.qubes-os.org/t/3354 . The user (the forum account owner) posts it, as a reply to post #19. Readers are people who followed the guide: Qubes users, not Qubes maintainers. The forum renders Markdown.

## What the note must contain, in this order

1. A courtesy line. The user's instruction, verbatim: "Write that sending is only a courtesy advisory and that there will be no human review, considering the fact it's also published in the public repo lab, it's overall better if an advisory is also sent to them". So: this is only a courtesy advisory; it comes from an AI-run security audit; no human reviewed it; the finding is already public in our lab repository, so it is better that readers of this guide also hear about it here. Link the advisory and the proof page (the live capture).
2. What leaks and when: the trigger and the observed count.
3. How a reader checks whether their setup is affected: one command or a few steps.
4. The fix in a few lines.

Style: a short, plain forum reply. No headings, no bullet lists, no bold labels. Links inline as [text](url), never bare URLs on their own line (the forum would show large previews). Commands in code blocks. No @-mentions (they ping people). Don't call it a Qubes OS bug: it is a gap in what the guide sets up.

## Verified facts

- The guide (first post, a wiki post, last edited 7 September 2023) says: "If your vpn connection goes down while you're browsing you can prevent dns-leak:" and then has the reader open the VPN qube's settings, Firewall rules tab, choose "Limit outgoing internet connections to…" and add the VPN server's `remote` address from the .ovpn file.
- Post #19 (March 2024) noticed that `qvm-firewall` shows `accept dns` after this, and asked whether that means the firewall doesn't work and DNS leaks. Nobody answered. This note answers it: yes, DNS and ping can leave outside the tunnel.
- Why (qubes-manager source, `write_firewall_conf`): in "Limit outgoing" mode the settings dialog always writes, after your addresses, a rule accepting DNS (`dns` special target) and a rule accepting ICMP, then drop. The firewall tab itself says that DNS requests and ICMP (pings) will be allowed.
- Live test on Qubes OS 4.3.2 (9 December 2026): the VPN qube had exactly the rules this GUI setting writes (the server address, then dns, icmp, drop). The tunnel was a stand-in (a dummy tun0 interface with the routes OpenVPN sets), not OpenVPN itself; the leak comes from the firewall rules and the DNS forwarding of Qubes, not from OpenVPN. A client qube behind the VPN qube sent 4 test DNS queries (3 to the Qubes DNS addresses, 1 straight to <public-ip>), a ping and a TCP connection; tcpdump ran on the uplink of sys-net.
- Result with the tunnel up: no test query or ping left sys-net. With the tunnel down: 3 of the 4 test DNS queries and the ping left sys-net in cleartext. The TCP connection and the query sent straight to <public-ip> were blocked.
- With a strict dom0 rule instead (the server address only, no dns and no icmp line), tunnel down: 0 packets left sys-net.
- Check, in dom0: `qvm-firewall sys-vpn list` (use the name of your VPN qube). A line with `dns` in the SPECIAL TARGET column or `icmp` in the PROTOCOL column means DNS queries and pings from the qubes behind it can leave outside the tunnel when the VPN drops.
- Fix, in dom0. Shut down the qubes that use the VPN qube, then the VPN qube (`qvm-firewall reset` briefly allows everything):

```
qvm-firewall sys-vpn reset
qvm-firewall sys-vpn add accept dsthost=<remote address from your .ovpn file>
qvm-firewall sys-vpn del --rule-no 0
```

  `qvm-firewall sys-vpn list` must then show only the server line. This is the rule set that leaked 0 packets in the test (the test used the server's IP address; `dsthost=` also takes the host name the guide uses).
- Afterwards the Firewall rules tab in the qube's settings says "Firewall has been modified manually. Please use the 'qvm-firewall' command in dom0 for any further configuration." That is expected. Optional, one clause at most.
- Optional second layer inside the VPN qube, without a template edit: section 21.2 of our workarounds page (`50-vpn-fail-closed`). In the same live test, it leaked 0 packets with the tunnel down even with the GUI rules still in place. One clause at most.

## Links (use exactly these)

- Advisory: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md
- Proof page (live capture, before and after; the #3354 part is section D): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt
- Workarounds, section 21.2 (second layer): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/WORKAROUNDS.md#212-a-vpn-kill-switch-for-one-vpn-qube-without-a-template-edit

## Don't say

- That the test ran OpenVPN or the ovpn.com service (it used a stand-in tunnel interface).
- That TCP leaked (it didn't).
- That this is a Qubes OS bug or that the GUI is wrong; the GUI says DNS and ICMP stay allowed.
- Anything about other guides or about how the audit works beyond the courtesy line.
- "I tested": the poster didn't run the test; say "the audit" or "our test".
