### Qubes OS release

R4.3 (qubes-core-agent-networking-4.3.48-1.fc44 in sys-firewall)

### Brief summary

The Qubes firewall lets a net qube forward new, unsolicited uplink packets through any non-vif interface. A VPN tunnel is one example. Downstream interfaces (vif*) are filtered.

### Steps to reproduce

Run in dom0 with sys-net as sys-firewall's net qube. 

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

The counter on wg_test0 recorded all 3 packets:
```
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
```

### Additional information

- Cause: `qubes-firewall` drops forwarded packets by default but exempts those arriving on non-vif interfaces. `qubes` accepts them by default. Code: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L658-L664
- A fix must keep container bridges and NetworkManager shared hotspots working (see #3644 and #8222).
- Fix: QubesOS/qubes-core-agent-linux#705 (open) makes the `qubes` table drop unsolicited forwarding from uplinks by default.
- Proof (stock packages, 14 Dec 2026): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2bf6355e689efe19b9218464c5a6989d1f0a7025/proofs/QubesOS__qubes-issues__11320__stock-4.3.48/README.md

<details><summary>Decisive lines from the run</summary>

Check the counter because the dummy interface has no responder. Masquerading sets the source on wg_test0 to sys-firewall’s address, 10.200.0.1.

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
