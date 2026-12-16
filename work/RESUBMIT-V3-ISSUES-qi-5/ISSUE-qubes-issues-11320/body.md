### Qubes OS release

R4.3 (qubes-core-agent-networking-4.3.48-1.fc44 in sys-firewall)

### Brief summary

A net qube forwards new, unsolicited packets from its uplink out of any interface that doesn't lead to a downstream qube. Examples include a VPN tunnel, a container bridge or a second network card. Downstream interfaces (vif*) are filtered.

### Steps to reproduce

Run these in dom0, with sys-net as the net qube of sys-firewall. 

1. ```
   qvm-run -p -u root sys-firewall 'ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
   ```
2. ```
   qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'
   ```
3. ```
   qvm-run -p -u root sys-net "ip route replace 10.200.0.2/32 via $(qvm-prefs sys-firewall ip) && ping -c 3 -W 1 -n 10.200.0.2 || true"
   ```
4. ```
   qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
   ```
5. Clean up:
   ```
   qvm-run -p -u root sys-firewall 'nft flush chain ip qubes trace_out && nft delete chain ip qubes trace_out; ip link del wg_test0'
   qvm-run -p -u root sys-net 'ip route del 10.200.0.2/32'
   ```

### Expected behavior

sys-firewall drops the pings, and the counter stays at 0 packets.

### Actual behavior

All 3 pings went out of wg_test0:
```
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
```

### Additional information

- Cause: the forward chain of the qubes-firewall table has policy drop, but its rule `iifname != "vif*" accept` exempts everything that doesn't come from a vif interface. The forward chain of the qubes table has policy accept, so nothing stops these packets. Code: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L658-L664
- The exemption came with the fixes for #3644 and #8222. A fix must preserve their support for container bridges and NetworkManager shared hotspots.
- Fix: QubesOS/qubes-core-agent-linux#705 (open). The forward chain of the qubes table drops by default and accepts forwarding only from downstream qubes, NetworkManager shared hotspots and local bridges.
- Workaround: none tested.
- Proof (a run of these steps on stock packages, 14 Dec 2026): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2bf6355e689efe19b9218464c5a6989d1f0a7025/proofs/QubesOS__qubes-issues__11320__stock-4.3.48/README.md

<details><summary>Decisive lines from the run</summary>

Nothing behind the dummy interface replies, so check the counter. Masquerading sets the source on wg_test0 to sys-firewall’s address, 10.200.0.1.

```
$ qvm-run -p sys-firewall 'rpm -q qubes-core-agent-networking'
qubes-core-agent-networking-4.3.48-1.fc44.noarch
$ qvm-run -p -u root sys-net "ip route replace 10.200.0.2/32 via $(qvm-prefs sys-firewall ip) && ping -c 3 -W 1 -n 10.200.0.2 || true"
3 packets transmitted, 0 received, 100% packet loss, time 2054ms
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.
