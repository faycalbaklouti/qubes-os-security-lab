### Qubes OS release

R4.3 (`qubes-core-agent-networking` 4.3.48)

### Brief summary

A net qube's default firewall rules accept new connections between any two of its interfaces that don't lead to a connected qube. They accept connections from the uplink into a VPN tunnel, for example, and between wired Ethernet and Wi-Fi when both are connected. They still drop new connections toward the connected qubes.

### Steps to reproduce

Run the steps in dom0 of a test system where sys-net is the net qube of sys-firewall. They add the interface `wg_test0` with the network 10.200.0.0/24 and the nft chain `trace_out` to sys-firewall, and a route to sys-net. Those names and that network must be unused.

1. Replace `SYS_FIREWALL_IP` in step 4 with the address printed here:

   ```sh
   qvm-prefs sys-firewall ip
   ```

2. Add the test interface to sys-firewall:

   ```sh
   qvm-run -p -u root sys-firewall 'ip link del wg_test0 2>/dev/null || true; ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
   ```

3. Count the packets that sys-firewall sends on `wg_test0`, whose source address it rewrites to 10.200.0.1 (the counter starts at 0):

   ```sh
   qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'
   ```

4. In sys-net, route 10.200.0.2 through sys-firewall and send three pings:

   ```sh
   qvm-run -p -u root sys-net 'ip route replace 10.200.0.2/32 via SYS_FIREWALL_IP && ping -c 3 -W 1 -n 10.200.0.2 || true'
   ```

5. Read the counter:

   ```sh
   qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
   ```

Restart sys-firewall and sys-net to remove the test setup.

### Expected behavior

sys-firewall drops the pings, so the counter stays at 0.

### Actual behavior

The counter shows that sys-firewall sent all three pings out on `wg_test0`. They get no reply because nothing answers on that interface.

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

Two forward chains decide this. In `table ip qubes`, the chain accepts by default and drops only new connections toward qubes. In `table ip qubes-firewall`, the chain drops by default but accepts everything that doesn't come in on a `vif*` interface ([code at v4.3.48](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L650-L664)). The IPv6 forward chains use the same rules.

The `vif*` exemption comes from the fix for #3644. The fix for #8222 then removed a rule in `table ip qubes` that dropped traffic from other interfaces, to restore container networking and wireless hotspots. HW42 gives this history in the comments below, with the Docker and NetworkManager rules that a fix has to keep working.

Proposed fix: QubesOS/qubes-core-agent-linux#705.

Trace of the stock run of these steps ([full file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)):

<details><summary>Trace: stock qubes-core-agent-networking 4.3.48 on Qubes OS 4.3.2 in a virtual machine</summary>

One comment line that names the wrong interface group is cut and marked `[...]`. The header of the full file gives the cause I first reported, which is outdated. Its second run tests a hand-written rule, not the proposed fix.

```text
$ rpm -q qubes-core-dom0 ... && qvm-run -p sys-firewall 'rpm -q qubes-core-agent ...'
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
xen-hypervisor-4.19.6-6.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
kernel-6.18.63-1.qubes.fc41.x86_64
kernel-6.18.64-1.qubes.fc41.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch

$ qvm-prefs sys-firewall ip
10.138.38.122
(rc=0)

# Inspect stock qubes-ipv4.nft forward and postrouting chains on live sys-firewall:
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes forward; nft list chain ip qubes postrouting'
table ip qubes {
	chain forward {
		type filter hook forward priority filter; policy accept;
		jump custom-forward
		ct state invalid counter packets 0 bytes 0 drop
		ct state established,related accept
		oifgroup 2 counter packets 0 bytes 0 drop
	}
}
table ip qubes {
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		oifgroup 2 accept
		oif "lo" accept
		masquerade
	}
}
(rc=0)

[...]
$ qvm-run -p -u root sys-firewall 'ip link del wg_test0 2>/dev/null || true; ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
(rc=0)

$ qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'
(rc=0)

# BEFORE observable: from upstream sys-net (connected to sys-firewall eth0, group 1), route 10.200.0.2/32 via sys-firewall and send 3 packets:
$ qvm-run -p -u root sys-net 'ip route replace 10.200.0.2/32 via 10.138.38.122 && ping -c 3 -W 1 -n 10.200.0.2 || true'
PING 10.200.0.2 (10.200.0.2) 56(84) bytes of data.

--- 10.200.0.2 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2059ms
(rc=0)

$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
table ip qubes {
	chain trace_out {
		type filter hook postrouting priority srcnat + 10; policy accept;
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252
	}
}
(rc=0)
```

</details>

Models used: finding by an unknown model, verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2 (original title and body by Gemini 4 Neon).

Written with AI assistance.
