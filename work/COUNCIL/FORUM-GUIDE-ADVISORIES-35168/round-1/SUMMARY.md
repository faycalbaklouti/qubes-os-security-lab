# Council FORUM-GUIDE-ADVISORIES-35168, round 1 (reply, forum.qubes-os.org/t/35168), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut FORUM-35168.r1.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 35 s |
| reader FORUM-35168.r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## FORUM-35168.r1.md

Cut text: `/srv/lanes/council/FORUM-GUIDE-ADVISORIES-35168/round-1/cut-FORUM-35168.r1.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This is only a courtesy advisory. It comes from an AI-run security audit, and no human has reviewed it." WITH "This is only a courtesy advisory from an AI-run security audit. No human has reviewed it."
- REPLACE "The finding is already public in our lab repository, so I think it's better that people who followed this guide also hear about it here:" WITH "The finding is already public in our lab repository, so readers of this guide should hear about it here too:"
- REPLACE "After that, the `physical` namespace no longer has an eth0." WITH "The `physical` namespace loses eth0."
- REPLACE "The qubes behind sys-vpn then send their traffic outside the tunnel until sys-vpn is restarted." WITH "Traffic from qubes behind sys-vpn bypasses the tunnel until sys-vpn restarts."
- REPLACE "Our test ran on Qubes OS 4.3.2 with the guide set up as written, and nothing leaked while the tunnel was up." WITH "In our test on Qubes OS 4.3.2 with the guide set up as written, nothing leaked while the tunnel was up."
- REPLACE "After sys-vpn's net qube was switched to sys-net, a capture on sys-net's uplink showed 154 leaked lines, made up of DNS queries and TCP connection attempts from the client qube." WITH "After switching sys-vpn's net qube to sys-net, we captured 154 leaked lines on sys-net's uplink: DNS queries and TCP connection attempts from the client qube."
- REPLACE "After it was switched back to sys-firewall, the capture showed 116 more, including a ping." WITH "Switching back to sys-firewall leaked 116 more lines, including a ping."
- REPLACE "To check your setup, run this in dom0 after any change of sys-vpn's net qube:" WITH "After any change to sys-vpn's net qube, check the route from dom0:"
- REPLACE "The guide's working state shows `default dev wg0`. If you see a default route via `eth0`, your traffic is leaking." WITH "Expect `default dev wg0`. A default route via `eth0` means your traffic is leaking."
- REPLACE "Here is the fix that held in our test." WITH "For the tested fix:"
- REPLACE "Then run this in dom0, with the IP and port from the `Endpoint =` line of your wg0.conf:" WITH "In dom0, use the IP and port from the `Endpoint =` line in wg0.conf:"
- REPLACE "This fix is for the setup in the first post." WITH "This fix applies to the first post's setup."
- REPLACE "The scripts in later replies read PHYSICAL_ROUTE from `ip route` and look up the endpoint by name, so they probably won't start with it; we didn't test them." WITH "Later scripts read PHYSICAL_ROUTE from `ip route` and resolve the endpoint by name, so they probably won't start with this fix. We didn't test them."
- REPLACE "With both parts in place, the same test leaked 0 lines after each net qube change." WITH "With both parts, the same test leaked 0 lines after each net qube change."
- REPLACE "Lookups and connections through the tunnel stopped working too, so the setup now fails closed instead of leaking." WITH "Lookups and connections through the tunnel also failed, so the setup fails closed."

### Reader

1. The guide’s WireGuard setup can let traffic bypass the VPN when someone changes sys-vpn’s net qube. The advisory reports a live reproduction and describes a workaround that blocks traffic until sys-vpn restarts.

2. Users following the first post’s instructions can expose DNS queries and connection attempts from qubes behind sys-vpn. Changing its net qube creates a new default route outside the tunnel, even when switching back to sys-firewall.

3. The advisory proposes disabling the automatic default route, restricting sys-vpn’s firewall to the WireGuard endpoint and adding a kill switch inside sys-vpn. The tested setup blocked all traffic after a net qube change until restart.

4. The workaround prevents traffic from leaving outside the tunnel when Qubes replaces the network interface. The text doesn’t explain why all three measures are necessary or what each contributes.

5. I’d check whether normal DNS and connections through the tunnel recover after restarting sys-vpn. I’d also ask how users can identify which version of the guide they followed before applying a workaround that may prevent later scripts from starting.

6. I would have skimmed these sentences:
   - “This is only a courtesy advisory from an AI-run security audit.”
   - “The finding is already public in our lab repository, so readers of this guide should hear about it here too: [advisory](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md), [live capture, before and after](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt).”
   - “The capture confirms the guess in post #14.”

7. There’s no “Testing and verification” section to open. I’d open the linked capture to check whether the test showed that the VPN worked again after restart. The visible text establishes that traffic stopped, but not that connectivity recovered.
