<details><summary>Before: stock qubes-core-agent 4.3.48 NetVM (bare metal)</summary>

```
### run stock case 711: NetVM e2e-l4-n711s template fedora-44-xfce  [2026-12-12T19:48:23Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
ipv6 feature on e2e-l4-n711s: '' (empty = IPv6 off, the default)
qubes-core-agent-networking-4.3.48-1.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
conntrack-tools-1.4.9-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
e07a2ba3a5d80021137d55052bfae31f61c4528a6e9c5d7f7523f766110f1349  /usr/lib/qubes/init/qubes-iptables
3228a04c3d56aa773a332d2c8eeb1456104d580d6f3763a4af0316fac3d476c3  /etc/qubes/qubes-ipv6.nft
1e300fabc982b386b7fcf66fd1e34b0251ec9f7822b6ffc65fdcd3a3ab71da13  /etc/qubes/qubes-ipv6-disabled.nft
446823d3f5c3b3689bad2da5e0eb9c04d0db6e406a72fbfc37a362be6d790c33  /usr/lib/qubes/qubes-setup-dnat-to-ns
### set up two upstream DNS servers in e2e-l4-up: OLD 192.0.2.53, NEW 198.51.100.53  [2026-12-12T19:48:32Z]
4
dnat-rc=0
--- e2e-l4-n711s: phase A: DNS = OLD 192.0.2.53
Global:
Link 2 (eth0): 192.0.2.53
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 192.0.2.53
[conntrack udp/53, client socket sport=40053]
(none)
--- e2e-l4-n711s: phase A after 8s of client traffic
Global:
Link 2 (eth0): 192.0.2.53
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 192.0.2.53
[conntrack udp/53, client socket sport=40053]
udp      17 src=10.137.0.13 dst=10.139.1.1 sport=40053 dport=53 src=192.0.2.53 dst=10.137.0.16 sport=53 dport=40053 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
dnat-rc=0
--- e2e-l4-n711s: phase B: 9s after switch to NEW 198.51.100.53
Global:
Link 2 (eth0): 198.51.100.53
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 198.51.100.53
[conntrack udp/53, client socket sport=40053]
udp      17 src=10.137.0.13 dst=10.139.1.1 sport=40053 dport=53 src=192.0.2.53 dst=10.137.0.16 sport=53 dport=40053 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
dnat-rc=0
--- e2e-l4-n711s: phase C: end (dnat-dns in drop mode)
Global:
Link 2 (eth0):
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 drop
		ip daddr 10.139.1.1 tcp dport 53 drop
		ip daddr 10.139.1.2 udp dport 53 drop
		ip daddr 10.139.1.2 tcp dport 53 drop
[conntrack udp/53, client socket sport=40053]
udp      17 src=10.137.0.13 dst=10.139.1.1 sport=40053 dport=53 src=192.0.2.53 dst=10.137.0.16 sport=53 dport=40053 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
client: sent=60 replies=60 src_port=40053
--- e2e-l4-up: client-socket queries received per upstream server per phase
1797104916.853 MARK A-start OLD
1797104926.445 MARK B-start switched to NEW
1797104937.027 MARK C-start switched to drop
1797104947.484 MARK end
count A-start OLD 19
count B-start OLD 21
count C-start OLD 20
### TCP/53: one open TCP connection to 10.139.1.1:53 across the DNS switch  [2026-12-12T19:49:07Z]
dnat-rc=0
dnat-rc=0
dnat-rc=0
tcp client done
[TCP/53 messages received per server: OLD before switch is expected]
     24 OLD
OLD msg22
OLD msg23
### regression: after DNS restored, a fresh DNS query from the client works  [2026-12-12T19:49:26Z]
dnat-rc=0
client: sent=6 replies=6 src_port=40053
### end stock 711  [2026-12-12T19:50:01Z]
```

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-agent 4.3.48 + #711 RPMs (bare metal)</summary>

```
### run pr711 case 711: NetVM e2e-l4-f711 template e2e-l4-t711  [2026-12-12T19:50:01Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
ipv6 feature on e2e-l4-f711: '' (empty = IPv6 off, the default)
qubes-core-agent-networking-4.3.48-1.l4pr711.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
conntrack-tools-1.4.9-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
e07a2ba3a5d80021137d55052bfae31f61c4528a6e9c5d7f7523f766110f1349  /usr/lib/qubes/init/qubes-iptables
3228a04c3d56aa773a332d2c8eeb1456104d580d6f3763a4af0316fac3d476c3  /etc/qubes/qubes-ipv6.nft
1e300fabc982b386b7fcf66fd1e34b0251ec9f7822b6ffc65fdcd3a3ab71da13  /etc/qubes/qubes-ipv6-disabled.nft
f2834c056212c9452acf457d392d1d8bbebb5eed03698b69e43ff1c2cecc5afd  /usr/lib/qubes/qubes-setup-dnat-to-ns
### set up two upstream DNS servers in e2e-l4-up: OLD 192.0.2.53, NEW 198.51.100.53  [2026-12-12T19:50:11Z]
4
dnat-rc=0
--- e2e-l4-f711: phase A: DNS = OLD 192.0.2.53
Global:
Link 2 (eth0): 192.0.2.53
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 192.0.2.53
[conntrack udp/53, client socket sport=40053]
(none)
--- e2e-l4-f711: phase A after 8s of client traffic
Global:
Link 2 (eth0): 192.0.2.53
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 192.0.2.53
[conntrack udp/53, client socket sport=40053]
udp      17 src=10.137.0.13 dst=10.139.1.1 sport=40053 dport=53 src=192.0.2.53 dst=10.137.0.17 sport=53 dport=40053 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
dnat-rc=0
--- e2e-l4-f711: phase B: 9s after switch to NEW 198.51.100.53
Global:
Link 2 (eth0): 198.51.100.53
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 198.51.100.53
[conntrack udp/53, client socket sport=40053]
udp      17 src=10.137.0.13 dst=10.139.1.1 sport=40053 dport=53 src=198.51.100.53 dst=10.137.0.17 sport=53 dport=40053 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
dnat-rc=0
--- e2e-l4-f711: phase C: end (dnat-dns in drop mode)
Global:
Link 2 (eth0):
	chain dnat-dns {
		ip daddr 10.139.1.1 udp dport 53 drop
		ip daddr 10.139.1.1 tcp dport 53 drop
		ip daddr 10.139.1.2 udp dport 53 drop
		ip daddr 10.139.1.2 tcp dport 53 drop
[conntrack udp/53, client socket sport=40053]
(none)
client: sent=52 replies=40 src_port=40053
--- e2e-l4-up: client-socket queries received per upstream server per phase
1797105015.721 MARK A-start OLD
1797105025.338 MARK B-start switched to NEW
1797105036.129 MARK C-start switched to drop
1797105047.470 MARK end
count A-start OLD 19
count B-start NEW 21
### TCP/53: one open TCP connection to 10.139.1.1:53 across the DNS switch  [2026-12-12T19:50:47Z]
dnat-rc=0
dnat-rc=0
dnat-rc=0
send error [Errno 104] Connection reset by peer
tcp client done
[TCP/53 messages received per server: OLD before switch is expected]
     11 OLD
OLD msg09
OLD msg10
### regression: after DNS restored, a fresh DNS query from the client works  [2026-12-12T19:51:06Z]
dnat-rc=0
client: sent=6 replies=6 src_port=40053
### end pr711 711  [2026-12-12T19:51:41Z]
```

Full log: `logs/after-pr711.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head 672cdac4: https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3187758605 (success).
</details>
