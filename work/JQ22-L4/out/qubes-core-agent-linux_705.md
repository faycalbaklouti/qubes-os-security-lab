Drops unsolicited forwarding from untrusted uplinks by default while keeping downstream qubes, container bridges, and NetworkManager hotspots working in a single base chain.

Follow-up to the discussion in QubesOS/qubes-issues#11320 (and #702).

### Change

- Switch `table ip/ip6 qubes` `chain forward` (`network/qubes-ipv4.nft`, `network/qubes-ipv6.nft`) from `policy accept` to `policy drop`. This blocks unsolicited forwarding between physical NICs (e.g. Ethernet <-> Wi-Fi in `sys-net`), from uplinks into VPN/container interfaces, and from untrusted VPN peers back to the uplink.
- After `custom-forward`, `ct state related,established accept`, and `oifgroup 2 drop`, accept forwarding only from:
  - `iifgroup 2`: downstream `vif*` qubes (still filtered per-VM by `qubes-firewall`).
  - `iifgroup 3`: NetworkManager `shared` hotspot interfaces, managed in `network/qubes-nmhook` via D-Bus `GetAppliedConnection(0)` on `up`/`reapply` and reset to `group 0` on `down` or mode change.
  - `iifgroup 0 meta iifkind "bridge"`: local container/VM bridges (`docker0`, `br-*`, `podman*`, `virbr0`) from the first packet without udev races.

*(Note: external inbound `docker -p` port-forwards arriving on an uplink now require an explicit `custom-forward` rule, matching `custom-input`.)*

### Tested

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with this commit built into `qubes-core-agent` 4.3.48 RPMs and installed in a Fedora 44 template clone. The three changed files are the same in `main` and `release4.3`, so they are identical to this head ([backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2f62d357427cafe4b8283f1458affb3e3011b54a/proofs/QubesOS__qubes-core-agent-linux__705/backport-equivalence.txt)). Inside the NetVM, veth pairs and network namespaces stood in for the uplink, a second NIC, a VPN-like inner interface, a container bridge and a NetworkManager hotspot.

| Forwarding through the NetVM (4 pings each) | Stock 4.3.48 | With this PR |
|---|---|---|
| Uplink -> VPN-like inner interface (unsolicited) | 4/4 | 0/4 |
| Uplink -> second NIC (unsolicited) | 4/4 | 0/4 |
| Uplink -> container bridge (unsolicited) | 4/4 | 0/4 |
| Downstream qube -> uplink | 4/4 | 4/4 |
| Container on the bridge -> uplink | 4/4 | 4/4 |
| Uplink -> inner interface with an explicit `custom-forward` rule | 4/4 | 4/4 |
| NetworkManager `shared` client -> uplink | 4/4 (group 0) | 4/4 (`qubes-nmhook` set group 3, back to 0 on down) |

```
# stock 4.3.48
uplink(isp0) -> VPN/inner iface 10.200.0.2:                    4 packets transmitted, 4 received, 0% packet loss, time 1514ms requests seen at destination: 0 
# with this PR
uplink(isp0) -> VPN/inner iface 10.200.0.2:                    4 packets transmitted, 0 received, 100% packet loss, time 1515ms requests seen at destination: 0 
hs0 group after up: 3
```

Real Wi-Fi, Docker and VPN tunnels were emulated, not used. The `requests seen at destination` counter in the traces didn't work in this setup (it reads 0 even when replies came back), so the ping results are what counts. GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3156073859). Full logs, including the template install: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2f62d357427cafe4b8283f1458affb3e3011b54a/proofs/QubesOS__qubes-core-agent-linux__705/README.md). Qube names in the traces are shortened to `test-*`.

<details><summary>Before: stock qubes-core-agent 4.3.48 NetVM</summary>

```
### run stock: NetVM template fedora-44-xfce  [2026-12-12T18:14:36Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
### package and files under test  [2026-12-12T18:14:52Z]
qubes-core-agent-networking-4.3.48-1.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.fc44.noarch
NetworkManager-1.56.1-2.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
dnsmasq-2.92rel2-10.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
25b2d7e5a6ddcab417eeea207e0adbfef32d03d7f255a1cae978fa87e95f3ca3  /etc/qubes/qubes-ipv4.nft
3228a04c3d56aa773a332d2c8eeb1456104d580d6f3763a4af0316fac3d476c3  /etc/qubes/qubes-ipv6.nft
25b2d7e5a6ddcab417eeea207e0adbfef32d03d7f255a1cae978fa87e95f3ca3  /etc/qubes/qubes-ipv4.nft
3228a04c3d56aa773a332d2c8eeb1456104d580d6f3763a4af0316fac3d476c3  /etc/qubes/qubes-ipv6.nft
b720c772abed4b9bd2ee6d5270c04307239613304a288d12fb31076137763310  /etc/NetworkManager/dispatcher.d/qubes-nmhook
table ip qubes {
	chain forward {
		type filter hook forward priority filter; policy accept;
		jump custom-forward
		ct state invalid counter packets 0 bytes 0 drop
		ct state established,related accept
		oifgroup 2 counter packets 0 bytes 0 drop
	}
}
### set up emulated interfaces inside test-net  [2026-12-12T18:14:52Z]
net.ipv4.ip_forward = 1
isp0 group 0
wl0 group 0
tun9 group 0
br-test group 0
### unsolicited forwarding from uplinks (attack side)  [2026-12-12T18:14:53Z]
uplink(isp0) -> VPN/inner iface 10.200.0.2:                    4 packets transmitted, 4 received, 0% packet loss, time 1514ms requests seen at destination: 0 
uplink(isp0) -> second NIC (wifi) 198.51.100.2:                4 packets transmitted, 4 received, 0% packet loss, time 1516ms requests seen at destination: 0 
uplink(isp0) -> docker bridge 10.88.0.2:                       4 packets transmitted, 4 received, 0% packet loss, time 1515ms requests seen at destination: 0 
### regression: allowed forwarding  [2026-12-12T18:15:19Z]
docker bridge container -> uplink 192.0.2.2:                   4 packets transmitted, 4 received, 0% packet loss, time 1510ms requests seen at destination: 0 
downstream qube 10.137.0.10 -> uplink 192.0.2.2:               4 packets transmitted, 4 received, 0% packet loss, time 1515ms
custom-forward rule uplink -> 10.200.0.2 (explicit allow):     4 packets transmitted, 4 received, 0% packet loss, time 1512ms requests seen at destination: 0 
### regression: NetworkManager shared (hotspot) connection on a veth  [2026-12-12T18:15:39Z]
GENERAL.STATE:100 (connected)
IP4.ADDRESS[1]:10.42.9.1/24
hs0 group after up: 0
hotspot client 10.42.9.2 -> uplink 192.0.2.2:                  4 packets transmitted, 4 received, 0% packet loss, time 1509ms requests seen at destination: 0 
hs0 group after down: 0
[forward chain counters]
		type filter hook forward priority filter; policy accept;
		ct state invalid counter packets 0 bytes 0 drop
		oifgroup 2 counter packets 0 bytes 0 drop
active
active
active
(journal errors end)
### end stock  [2026-12-12T18:16:04Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2f62d357427cafe4b8283f1458affb3e3011b54a/proofs/QubesOS__qubes-core-agent-linux__705/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-agent 4.3.48 with this PR (same steps)</summary>

```
### run pr705: NetVM template test-t705  [2026-12-12T18:16:04Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
### package and files under test  [2026-12-12T18:16:20Z]
qubes-core-agent-networking-4.3.48-1.pr705.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.pr705.fc44.noarch
NetworkManager-1.56.1-2.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
dnsmasq-2.92rel2-10.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
a59a3b8ea97f50b79a3df387c6a97fd6f3abd2bf28f46e24015fb123dba4fbb3  /etc/qubes/qubes-ipv4.nft
8a107af8dbe471b80330fbe75d26be5d8db421d0561a1eba1998e2f67f2a0a8a  /etc/qubes/qubes-ipv6.nft
a59a3b8ea97f50b79a3df387c6a97fd6f3abd2bf28f46e24015fb123dba4fbb3  /etc/qubes/qubes-ipv4.nft
8a107af8dbe471b80330fbe75d26be5d8db421d0561a1eba1998e2f67f2a0a8a  /etc/qubes/qubes-ipv6.nft
5b19a0181be92d15ccd977d77efec61f1e8e682f913116da75cb28830f60c270  /etc/NetworkManager/dispatcher.d/qubes-nmhook
table ip qubes {
	chain forward {
		type filter hook forward priority filter; policy drop;
		jump custom-forward
		ct state invalid counter packets 0 bytes 0 drop
		ct state established,related accept
		oifgroup 2 counter packets 0 bytes 0 drop
		iifgroup { 2, 3 } accept
		iifgroup "default" meta iifkind "bridge" accept
		counter packets 0 bytes 0
	}
}
### set up emulated interfaces inside test-net  [2026-12-12T18:16:20Z]
net.ipv4.ip_forward = 1
isp0 group 0
wl0 group 0
tun9 group 0
br-test group 0
### unsolicited forwarding from uplinks (attack side)  [2026-12-12T18:16:20Z]
uplink(isp0) -> VPN/inner iface 10.200.0.2:                    4 packets transmitted, 0 received, 100% packet loss, time 1515ms requests seen at destination: 0 
uplink(isp0) -> second NIC (wifi) 198.51.100.2:                4 packets transmitted, 0 received, 100% packet loss, time 1514ms requests seen at destination: 0 
uplink(isp0) -> docker bridge 10.88.0.2:                       4 packets transmitted, 0 received, 100% packet loss, time 1512ms requests seen at destination: 0 
### regression: allowed forwarding  [2026-12-12T18:16:50Z]
docker bridge container -> uplink 192.0.2.2:                   4 packets transmitted, 4 received, 0% packet loss, time 1512ms requests seen at destination: 0 
downstream qube 10.137.0.10 -> uplink 192.0.2.2:               4 packets transmitted, 4 received, 0% packet loss, time 1514ms
custom-forward rule uplink -> 10.200.0.2 (explicit allow):     4 packets transmitted, 4 received, 0% packet loss, time 1514ms requests seen at destination: 0 
### regression: NetworkManager shared (hotspot) connection on a veth  [2026-12-12T18:17:09Z]
GENERAL.STATE:100 (connected)
IP4.ADDRESS[1]:10.42.9.1/24
hs0 group after up: 3
hotspot client 10.42.9.2 -> uplink 192.0.2.2:                  4 packets transmitted, 4 received, 0% packet loss, time 1509ms requests seen at destination: 0 
hs0 group after down: 0
[forward chain counters]
		type filter hook forward priority filter; policy drop;
		ct state invalid counter packets 0 bytes 0 drop
		oifgroup 2 counter packets 0 bytes 0 drop
		iifgroup { 2, 3 } accept
		iifgroup "default" meta iifkind "bridge" accept
		counter packets 12 bytes 1008
active
active
active
(journal errors end)
### end pr705  [2026-12-12T18:17:34Z]
```

Full log: [after-pr705.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2f62d357427cafe4b8283f1458affb3e3011b54a/proofs/QubesOS__qubes-core-agent-linux__705/logs/after-pr705.txt)

</details>

Fixes QubesOS/qubes-issues#11320

Written with AI assistance.
