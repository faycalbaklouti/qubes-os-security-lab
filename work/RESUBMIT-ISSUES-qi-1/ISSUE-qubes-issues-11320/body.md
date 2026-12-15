### Qubes OS release

R4.3 (`qubes-core-agent-networking` 4.3.48)

### Brief summary

A net qube's default firewall rules accept new connections between any two of its interfaces that don't lead to downstream qubes. For example, they accept connections from an upstream net qube into a VPN tunnel, and between wired Ethernet and Wi-Fi when both are connected. They still drop new connections toward downstream qubes.

### Steps to reproduce

Run the steps in dom0 of a test system where sys-net is the net qube of sys-firewall. They add the interface `wg_test0` (10.200.0.0/24) and the nft chain `trace_out` in sys-firewall, and a route in sys-net. Those names and that network must be unused.

1. Add the test interface to sys-firewall:

   ```sh
   qvm-run -p -u root sys-firewall 'ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
   ```

2. Add a counter for packets that sys-firewall sends out on `wg_test0` with their source rewritten to 10.200.0.1:

   ```sh
   qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'
   ```

3. In sys-net, route 10.200.0.2 through sys-firewall and send three pings:

   ```sh
   qvm-run -p -u root sys-net "ip route replace 10.200.0.2/32 via $(qvm-prefs sys-firewall ip) && ping -c 3 -W 1 -n 10.200.0.2 || true"
   ```

4. Read the counter:

   ```sh
   qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
   ```

5. Remove the test setup:

   ```sh
   qvm-run -p -u root sys-firewall 'nft flush chain ip qubes trace_out && nft delete chain ip qubes trace_out; ip link del wg_test0'
   qvm-run -p -u root sys-net 'ip route del 10.200.0.2/32'
   ```

### Expected behavior

sys-firewall drops the pings, so the counter stays at 0.

### Actual behavior

The counter shows that sys-firewall sent all three pings out on `wg_test0`. They got no reply, because nothing answers on that interface.

```text
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
table ip qubes {
	chain trace_out {
		type filter hook postrouting priority srcnat + 10; policy accept;
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
	}
}
```

### Additional information

In `table ip qubes`, the forward chain accepts by default and drops new connections toward downstream qubes. Every net qube also runs the `qubes-firewall` service by default, and it adds `table ip qubes-firewall`. The forward chain of that table drops by default but accepts everything that doesn't come in on a `vif*` interface ([code at v4.3.48](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L658-L664)). The IPv6 forward chains use the same rules.

The exemption for interfaces other than `vif*` comes from the fix for #3644. The fix for #8222 then removed a rule in `table ip qubes` that dropped traffic from those interfaces, to restore container networking and wireless hotspots. HW42 posted the [Docker rules](https://github.com/QubesOS/qubes-issues/issues/11320#issuecomment-7369716338) and [NetworkManager rules](https://github.com/QubesOS/qubes-issues/issues/11320#issuecomment-7370198779) that a fix has to keep working.

Proposed fix: QubesOS/qubes-core-agent-linux#705.

<details><summary>Stock qubes-core-agent-networking 4.3.48 in sys-firewall: the steps above, run from a script in dom0</summary>

```text
$ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
exit status: 0
$ qvm-run -p sys-firewall 'rpm -q qubes-core-agent-networking'
qubes-core-agent-networking-4.3.48-1.fc44.noarch
exit status: 0
$ qvm-run -p -u root sys-firewall 'ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
exit status: 0
$ qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'
exit status: 0
$ qvm-run -p -u root sys-net "ip route replace 10.200.0.2/32 via $(qvm-prefs sys-firewall ip) && ping -c 3 -W 1 -n 10.200.0.2 || true"
PING 10.200.0.2 (10.200.0.2) 56(84) bytes of data.

--- 10.200.0.2 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2054ms

exit status: 0
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
table ip qubes {
	chain trace_out {
		type filter hook postrouting priority srcnat + 10; policy accept;
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
	}
}
exit status: 0
$ qvm-run -p -u root sys-firewall 'nft flush chain ip qubes trace_out && nft delete chain ip qubes trace_out; ip link del wg_test0'
exit status: 0
$ qvm-run -p -u root sys-net 'ip route del 10.200.0.2/32'
exit status: 0
```

</details>

Raw log: [run.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11320__stock-4.3.48/run.txt), with [notes on the run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11320__stock-4.3.48/README.md).

Models used: finding by an unknown model, verification by Gemini 4 Neon and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2 (original title and body by Gemini 4 Neon).

Written with AI assistance.
