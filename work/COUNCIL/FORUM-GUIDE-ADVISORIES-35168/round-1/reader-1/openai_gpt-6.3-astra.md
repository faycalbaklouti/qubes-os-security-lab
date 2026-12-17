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
