Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Bug report (Markdown template); kind bug, priority mid):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, related items); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
- No model names in the body. No @mentions. Don't call anything by internal names (no lab or host names).
- This is a bug, not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-core-agent-linux#705 is open and carries the explanation, so the issue stays short and points to it.

Facts:
- What the user sees: a net qube (sys-net, sys-firewall, a VPN qube) forwards new, unsolicited packets that arrive on its uplink out of any interface that doesn't lead to a downstream qube, for example a VPN tunnel interface, a container bridge, or a second network card (Ethernet and Wi-Fi both connected in sys-net).
- Who hits it and when: any net qube with an interface other than the vif interfaces of its downstream qubes, in the default configuration. Interfaces of downstream qubes (vif*) are filtered as expected.
- Cause (from HW42's analysis in the comments of this issue, which corrected our first explanation): the forward chain of the qubes-firewall table has policy drop, but its rule `iifname != "vif*" accept` exempts everything that doesn't come from a vif interface. The forward chain of the qubes table has policy accept, so nothing stops such packets. The exemption came with the fixes for QubesOS/qubes-issues#3644 (container bridges) and QubesOS/qubes-issues#8222 (NetworkManager shared hotspots), so a fix must keep those working.
- Cause permalink: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L658-L664
- Steps (run in dom0, with sys-net as the net qube of sys-firewall; they add a dummy interface and a packet counter in sys-firewall, then ping an address behind that interface from sys-net):
  1. qvm-run -p -u root sys-firewall 'ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
  2. qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'
  3. qvm-run -p -u root sys-net "ip route replace 10.200.0.2/32 via $(qvm-prefs sys-firewall ip) && ping -c 3 -W 1 -n 10.200.0.2 || true"
  4. qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
  Cleanup: qvm-run -p -u root sys-firewall 'nft flush chain ip qubes trace_out && nft delete chain ip qubes trace_out; ip link del wg_test0' and qvm-run -p -u root sys-net 'ip route del 10.200.0.2/32'
- Expected (observation to expect): sys-firewall drops the pings, and the counter stays at 0 packets.
- Actual (observed): the counter shows all 3 pings forwarded out of wg_test0 (`counter packets 3 bytes 252`). The source address on wg_test0 is sys-firewall's own, 10.200.0.1, because of the masquerade rule.
- Workaround: none tested.
- Affected releases: R4.3, observed with qubes-core-agent-networking-4.3.48-1.fc44 in sys-firewall (dom0 qubes-core-dom0-4.3.53-1.fc41).
- Fix: QubesOS/qubes-core-agent-linux#705 (open): the forward chain of the qubes table drops by default and accepts forwarding only from downstream qubes, NetworkManager shared hotspots and local bridges.
- Proof page (the run of these steps, 14 Dec 2026, stock packages): PROOF_URL
- Decisive lines for the fold (verbatim from the run):
```
$ qvm-run -p sys-firewall 'rpm -q qubes-core-agent-networking'
qubes-core-agent-networking-4.3.48-1.fc44.noarch
$ qvm-run -p -u root sys-net "ip route replace 10.200.0.2/32 via $(qvm-prefs sys-firewall ip) && ping -c 3 -W 1 -n 10.200.0.2 || true"
3 packets transmitted, 0 received, 100% packet loss, time 2054ms
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
```
  (The ping gets no reply because nothing answers behind the dummy interface; the counter is the observation.)
