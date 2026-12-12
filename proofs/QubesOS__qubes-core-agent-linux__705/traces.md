<details><summary>Before: stock qubes-core-agent 4.3.48 (bare metal)</summary>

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
### set up emulated interfaces inside e2e-l4-net  [2026-12-12T18:14:52Z]
net.ipv4.ip_forward = 1
isp0 group 0
wl0 group 0
tun9 group 0
br-l4 group 0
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

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-agent 4.3.48 + #705 RPMs (bare metal)</summary>

```
### run pr705: NetVM template e2e-l4-t705  [2026-12-12T18:16:04Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
### package and files under test  [2026-12-12T18:16:20Z]
qubes-core-agent-networking-4.3.48-1.l4pr705.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.l4pr705.fc44.noarch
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
### set up emulated interfaces inside e2e-l4-net  [2026-12-12T18:16:20Z]
net.ipv4.ip_forward = 1
isp0 group 0
wl0 group 0
tun9 group 0
br-l4 group 0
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

Full log: `logs/after-pr705.txt`
</details>

<details><summary>Template install of the PR RPMs</summary>

```
dfaae08a4e00aa02aa6032e9aaa2eec8f656e077625e8df67d8c92942fbbea38  qubes-core-agent-dom0-updates-4.3.48-1.l4pr705.fc44.noarch.rpm
upgrading: ./qubes-core-agent-4.3.48-1.l4pr705.fc44.x86_64.rpm ./qubes-core-agent-dom0-updates-4.3.48-1.l4pr705.fc44.noarch.rpm ./qubes-core-agent-network-manager-4.3.48-1.l4pr705.fc44.noarch.rpm ./qubes-core-agent-networking-4.3.48-1.l4pr705.fc44.noarch.rpm ./qubes-core-agent-passwordless-root-4.3.48-1.l4pr705.fc44.noarch.rpm ./qubes-core-agent-selinux-4.3.48-1.l4pr705.fc44.noarch.rpm ./qubes-core-agent-systemd-4.3.48-1.l4pr705.fc44.x86_64.rpm ./qubes-core-agent-thunar-4.3.48-1.l4pr705.fc44.x86_64.rpm
launched
install rc=0
[16/18] Removing qubes-core-agent-passw 100% |  93.0   B/s |   3.0   B |  00m00s
[17/18] Removing qubes-core-agent-0:4.3 100% |  15.0 KiB/s | 354.0   B |  00m00s
[18/18] Removing qubes-core-agent-selin 100% |   0.0   B/s |  11.0   B |  00m15s
Warning: skipped OpenPGP checks for 8 packages from repository: @commandline
Complete!
[installed after]
qubes-core-agent-4.3.48-1.l4pr705.fc44.x86_64
qubes-core-agent-dom0-updates-4.3.48-1.l4pr705.fc44.noarch
qubes-core-agent-network-manager-4.3.48-1.l4pr705.fc44.noarch
qubes-core-agent-networking-4.3.48-1.l4pr705.fc44.noarch
qubes-core-agent-passwordless-root-4.3.48-1.l4pr705.fc44.noarch
qubes-core-agent-selinux-4.3.48-1.l4pr705.fc44.noarch
qubes-core-agent-systemd-4.3.48-1.l4pr705.fc44.x86_64
qubes-core-agent-thunar-4.3.48-1.l4pr705.fc44.x86_64
[verify end]
MKTPL_DONE e2e-l4-t705
```

Full log: `logs/template-install.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head 64d6fd7d: https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3156073859 (success).
</details>
