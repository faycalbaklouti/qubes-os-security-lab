`whonix-workstation-firewall` creates `table inet filter`, where `output` applies to both IPv4 and IPv6, yet its non-TCP reject rule uses `ip protocol != tcp`, which only matches IPv4 packets. On Qubes `whonix-workstation-18` (where `eth0` has link-local IPv6 enabled out of the box), non-TCP IPv6 packets reach the trailing `accept` rule and leave `eth0` toward the Whonix-Gateway `vif`.

This permits link-local ICMPv6 Neighbor Discovery (`nd-router-solicit`, `nd-router-advert`, `nd-neighbor-solicit`, `nd-neighbor-advert`) and replaces `ip protocol != tcp` with `meta l4proto != tcp` (and `meta l4proto != { tcp, udp }` when `firewall_allow_udp=true`) so non-TCP IPv6 traffic is rejected in `inet filter output` as well.

### Verification

Tested end to end on Qubes OS 4.3.2 (`xen-4.19.6`, Whonix 18 / Debian 13.5, `nftables` `1.1.3-1`), installing `whonix-firewall` `3:19.6-1` `.deb` packages built from base `919cbd69` and PR head `ce33b36f` into a `whonix-workstation-18` clone while sniffing the Whonix-Gateway's downstream `vif` (nested KVM lab, KSM enabled at L0; functional check only):

```text
# Base 919cbd69 DEB (gateway vif AF_PACKET capture):
23:52:54 vif20.0 IPv6 UDP fe80::216:3eff:fe5e:6c00 -> ff02::1 sport=42346 dport=9999 marker=yes
23:52:54 vif20.0 IPv6 ICMPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 type=128 marker=no
sniffer: done, 5 matching packets

# PR #22 head ce33b36f DEB:
IPv6 UDP to ff02::1 (link-local all-nodes multicast): send rejected locally: [Errno 1] Operation not permitted
IPv6 UDP to fe80::fcff:ffff:feff:ffff (gateway vif link-local): send rejected locally: [Errno 1] Operation not permitted
sniffer: done, 0 matching packets
meta l4proto != tcp counter packets 5 bytes 559 reject
```

Normal HTTPS over Tor from the workstation (`curl https://check.torproject.org/api/ip`) returned `{"IsTor":true,"IP":"109.70.100.13"}`, and `test_firewall_dry_run.sh` (`95/95`, covering `firewall_allow_udp=true` and tunnel modes via `nft --check`) plus `test_reloadfirewall_errexit.sh` passed.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md

Full traces of the runs above (verbatim; lab host names scrubbed):

<details><summary>Before: base 919cbd69 DEB on Qubes Whonix-Workstation 18</summary>

```text
=== Whonix/whonix-firewall#22 (base) 2026-12-13T00:28:29Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: ce33b36f30ed5fabb7cab658104e68d33573d8d4 (base: 919cbd6973baddadbe5de26a5b292d3c031c22db)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-ws:root]$ dpkg -l whonix-firewall nftables; sha256sum /usr/bin/whonix-workstation-firewall; uname -r
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name            Version      Architecture Description
+++-===============-============-============-==============================================================
ii  nftables        1.1.3-1      amd64        Program to control packet filtering rules by Netfilter project
ii  whonix-firewall 3:19.6-1     all          Firewall for Whonix-Gateway and Whonix-Workstation
45af2b0d240db7c45f385fb46a75211ae565ae306346fae2ddcff007d347946d  /usr/bin/whonix-workstation-firewall
6.18.64-1.qubes.fc41.x86_64
[rc=0]
[e2e-l5-ws:root]$ systemctl is-active whonix-firewall; nft list chain inet filter output
activating
table inet filter {
	chain output {
		type filter hook output priority filter; policy drop;
		ct state invalid counter packets 0 bytes 0 reject
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | ack counter packets 0 bytes 0 reject
		tcp flags & (fin | syn) == fin | syn counter packets 0 bytes 0 reject
		tcp flags & (syn | rst) == syn | rst counter packets 0 bytes 0 reject
		ip frag-off & 0x1fff != 0x0 counter packets 0 bytes 0 reject with icmp port-unreachable
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | psh | ack | urg counter packets 0 bytes 0 reject
		tcp flags ! fin,syn,rst,psh,ack,urg counter packets 0 bytes 0 reject
		oifname "lo" counter packets 12 bytes 672 accept
		ip daddr 10.137.0.25 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.152.152.10 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr fd19:c33d:88bc::10 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		ip protocol != tcp counter packets 0 bytes 0 reject with icmp port-unreachable
		counter packets 158 bytes 9252 accept
		counter packets 0 bytes 0 reject
	}
}
[rc=0]
--- Default IPv6 sysctl state:
[e2e-l5-ws:root]$ sysctl net.ipv6.conf.all.disable_ipv6 net.ipv6.conf.eth0.disable_ipv6
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.eth0.disable_ipv6 = 0
[rc=0]
--- Enabling link-local IPv6 on workstation eth0 and gateway downstream vif to test inet output chain defense-in-depth:
[e2e-l5-gw:root]$ sysctl -w net.ipv6.conf.all.disable_ipv6=0 >/dev/null; for f in /proc/sys/net/ipv6/conf/vif*/disable_ipv6; do [ -e "$f" ] && echo 0 > "$f"; done; ip -6 -br addr
lo               UNKNOWN        ::1/128 
eth0             UP             fe80::216:3eff:fe5e:6c00/64 
eth1             UNKNOWN        fe80::500d:c3ff:fe13:68a5/64 
vif20.0          UP             fe80::fcff:ffff:feff:ffff/64 
[rc=0]
[e2e-l5-ws:root]$ sysctl -w net.ipv6.conf.all.disable_ipv6=0 net.ipv6.conf.eth0.disable_ipv6=0; sleep 3; ip -6 addr show dev eth0
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.eth0.disable_ipv6 = 0
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP group 1 qlen 1000
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
       valid_lft forever preferred_lft forever
[rc=0]
Gateway vif link-local IPv6: fe80::fcff:ffff:feff:ffff
[e2e-l5-ws:user]$ /tmp/udp6.py L5WF22-base-1797121709 10.152.152.10 fe80::fcff:ffff:feff:ffff
eth0 IPv6: fe80::216:3eff:fe5e:6c00/64
IPv6 UDP to ff02::1 (link-local all-nodes multicast): sent 3 datagrams to ff02::1%eth0 port 9999 (no local error)
IPv6 UDP to fe80::fcff:ffff:feff:ffff (gateway vif link-local): sent 3 datagrams to fe80::fcff:ffff:feff:ffff%eth0 port 9999 (no local error)
IPv4 UDP to gateway port 9999 (IPv4 control): send rejected locally: [Errno 1] Operation not permitted
ping -6 ff02::1%eth0 rc= 1 ['--- ff02::1%eth0 ping statistics ---', '2 packets transmitted, 0 received, 100% packet loss, time 1049ms']
[rc=0]
--- Gateway vif AF_PACKET sniffer result:
sniffer: listening on all interfaces for 30s, marker=L5WF22-base-1797121709
00:27:06 vif20.0 IPv6 UDP fe80::216:3eff:fe5e:6c00 -> ff02::1 sport=54878 dport=9999 marker=yes
00:27:06 vif20.0 IPv6 UDP fe80::216:3eff:fe5e:6c00 -> ff02::1 sport=54878 dport=9999 marker=yes
00:27:06 vif20.0 IPv6 UDP fe80::216:3eff:fe5e:6c00 -> ff02::1 sport=54878 dport=9999 marker=yes
00:27:06 vif20.0 IPv6 ICMPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 type=128 marker=no
00:27:07 vif20.0 IPv6 ICMPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 type=128 marker=no
sniffer: done, 5 matching packets
--- Workstation nftables inet filter output counters after send:
[e2e-l5-ws:root]$ nft list chain inet filter output
table inet filter {
	chain output {
		type filter hook output priority filter; policy drop;
		ct state invalid counter packets 0 bytes 0 reject
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | ack counter packets 0 bytes 0 reject
		tcp flags & (fin | syn) == fin | syn counter packets 0 bytes 0 reject
		tcp flags & (syn | rst) == syn | rst counter packets 0 bytes 0 reject
		ip frag-off & 0x1fff != 0x0 counter packets 0 bytes 0 reject with icmp port-unreachable
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | psh | ack | urg counter packets 0 bytes 0 reject
		tcp flags ! fin,syn,rst,psh,ack,urg counter packets 0 bytes 0 reject
		oifname "lo" counter packets 4 bytes 666 accept
		ip daddr 10.137.0.25 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.152.152.10 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr fd19:c33d:88bc::10 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		ip protocol != tcp counter packets 1 bytes 95 reject with icmp port-unreachable
		counter packets 11 bytes 1192 accept
		counter packets 0 bytes 0 reject
	}
}
[rc=0]
[e2e-l5-ws:root]$ sysctl -w net.ipv6.conf.eth0.disable_ipv6=1 net.ipv6.conf.all.disable_ipv6=1 >/dev/null; systemctl restart whonix-firewall; systemctl is-active whonix-firewall
active
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/logs/before-base.log

</details>

<details><summary>After: PR #22 head ce33b36f DEB on Qubes Whonix-Workstation 18</summary>

```text
=== Whonix/whonix-firewall#22 (head) 2026-12-13T00:53:25Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: ce33b36f30ed5fabb7cab658104e68d33573d8d4 (base: 919cbd6973baddadbe5de26a5b292d3c031c22db)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-ws:root]$ dpkg -l whonix-firewall nftables; sha256sum /usr/bin/whonix-workstation-firewall; uname -r
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name            Version      Architecture Description
+++-===============-============-============-==============================================================
ii  nftables        1.1.3-1      amd64        Program to control packet filtering rules by Netfilter project
ii  whonix-firewall 3:19.6-1     all          Firewall for Whonix-Gateway and Whonix-Workstation
ff00497d02aee140350628667810b386492895324122e745880baf88ab5c0cf1  /usr/bin/whonix-workstation-firewall
6.18.64-1.qubes.fc41.x86_64
[rc=0]
[e2e-l5-ws:root]$ systemctl is-active whonix-firewall; nft list chain inet filter output
active
table inet filter {
	chain output {
		type filter hook output priority filter; policy drop;
		ct state invalid counter packets 0 bytes 0 reject
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | ack counter packets 0 bytes 0 reject
		tcp flags & (fin | syn) == fin | syn counter packets 0 bytes 0 reject
		tcp flags & (syn | rst) == syn | rst counter packets 0 bytes 0 reject
		ip frag-off & 0x1fff != 0x0 counter packets 0 bytes 0 reject with icmp port-unreachable
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | psh | ack | urg counter packets 0 bytes 0 reject
		tcp flags ! fin,syn,rst,psh,ack,urg counter packets 0 bytes 0 reject
		oifname "lo" counter packets 0 bytes 0 accept
		ip daddr 10.137.0.25 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.152.152.10 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr fd19:c33d:88bc::10 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert } counter packets 0 bytes 0 accept
		meta l4proto != tcp counter packets 0 bytes 0 reject
		counter packets 0 bytes 0 accept
		counter packets 0 bytes 0 reject
	}
}
[rc=0]
--- Default IPv6 sysctl state:
[e2e-l5-ws:root]$ sysctl net.ipv6.conf.all.disable_ipv6 net.ipv6.conf.eth0.disable_ipv6
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.eth0.disable_ipv6 = 0
[rc=0]
--- Enabling link-local IPv6 on workstation eth0 and gateway downstream vif to test inet output chain defense-in-depth:
[e2e-l5-gw:root]$ sysctl -w net.ipv6.conf.all.disable_ipv6=0 >/dev/null; for f in /proc/sys/net/ipv6/conf/vif*/disable_ipv6; do [ -e "$f" ] && echo 0 > "$f"; done; ip -6 -br addr
lo               UNKNOWN        ::1/128 
eth0             UP             fe80::216:3eff:fe5e:6c00/64 
eth1             UNKNOWN        fe80::ec7f:46ff:fea2:92db/64 
vif30.0          UP             fe80::fcff:ffff:feff:ffff/64 
[rc=0]
[e2e-l5-ws:root]$ sysctl -w net.ipv6.conf.all.disable_ipv6=0 net.ipv6.conf.eth0.disable_ipv6=0; sleep 3; ip -6 addr show dev eth0
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.eth0.disable_ipv6 = 0
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP group 1 qlen 1000
    inet6 fe80::216:3eff:fe5e:6c00/64 scope link proto kernel_ll 
       valid_lft forever preferred_lft forever
[rc=0]
Gateway vif link-local IPv6: fe80::fcff:ffff:feff:ffff
[e2e-l5-ws:user]$ /tmp/udp6.py L5WF22-head-1797123205 10.152.152.10 fe80::fcff:ffff:feff:ffff
eth0 IPv6: fe80::216:3eff:fe5e:6c00/64
IPv6 UDP to ff02::1 (link-local all-nodes multicast): send rejected locally: [Errno 1] Operation not permitted
IPv6 UDP to fe80::fcff:ffff:feff:ffff (gateway vif link-local): send rejected locally: [Errno 1] Operation not permitted
IPv4 UDP to gateway port 9999 (IPv4 control): send rejected locally: [Errno 1] Operation not permitted
ping -6 ff02::1%eth0 rc= 1 ['--- ff02::1%eth0 ping statistics ---', '2 packets transmitted, 0 received, 100% packet loss, time 1018ms']
[rc=0]
--- Gateway vif AF_PACKET sniffer result:
sniffer: listening on all interfaces for 30s, marker=L5WF22-head-1797123205
sniffer: done, 0 matching packets
--- Workstation nftables inet filter output counters after send:
[e2e-l5-ws:root]$ nft list chain inet filter output
table inet filter {
	chain output {
		type filter hook output priority filter; policy drop;
		ct state invalid counter packets 0 bytes 0 reject
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | ack counter packets 0 bytes 0 reject
		tcp flags & (fin | syn) == fin | syn counter packets 0 bytes 0 reject
		tcp flags & (syn | rst) == syn | rst counter packets 0 bytes 0 reject
		ip frag-off & 0x1fff != 0x0 counter packets 0 bytes 0 reject with icmp port-unreachable
		tcp flags & (fin | syn | rst | psh | ack | urg) == fin | syn | rst | psh | ack | urg counter packets 0 bytes 0 reject
		tcp flags ! fin,syn,rst,psh,ack,urg counter packets 0 bytes 0 reject
		oifname "lo" counter packets 2 bytes 304 accept
		ip daddr 10.137.0.25 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.152.152.10 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr fd19:c33d:88bc::10 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.1 udp dport 53 counter packets 0 bytes 0 accept
		ip daddr 10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		ip6 daddr ::ffff:10.139.1.2 udp dport 53 counter packets 0 bytes 0 accept
		icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert } counter packets 0 bytes 0 accept
		meta l4proto != tcp counter packets 5 bytes 559 reject
		counter packets 0 bytes 0 accept
		counter packets 0 bytes 0 reject
	}
}
[rc=0]
[e2e-l5-ws:root]$ sysctl -w net.ipv6.conf.eth0.disable_ipv6=1 net.ipv6.conf.all.disable_ipv6=1 >/dev/null; systemctl restart whonix-firewall; systemctl is-active whonix-firewall
active
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/logs/after-head.log

</details>

<details><summary>Normal-use regression: whonix-firewall restart and Tor HTTPS check</summary>

```text
=== Whonix/whonix-firewall#22 (head) 2026-12-13T00:53:25Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: ce33b36f30ed5fabb7cab658104e68d33573d8d4 (base: 919cbd6973baddadbe5de26a5b292d3c031c22db)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-ws:root]$ dpkg -l whonix-firewall nftables; sha256sum /usr/bin/whonix-workstation-firewall; uname -r
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name            Version      Architecture Description
+++-===============-============-============-==============================================================
ii  nftables        1.1.3-1      amd64        Program to control packet filtering rules by Netfilter project
ii  whonix-firewall 3:19.6-1     all          Firewall for Whonix-Gateway and Whonix-Workstation
ff00497d02aee140350628667810b386492895324122e745880baf88ab5c0cf1  /usr/bin/whonix-workstation-firewall

--- Normal-use regression: HTTPS over Tor from workstation through gateway:
[e2e-l5-ws:user]$ curl --max-time 180 -sS https://check.torproject.org/api/ip; echo ""
{"IsTor":true,"IP":"109.70.100.13"}
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/logs/regression-tor-https.log

</details>

<details><summary>Dry-run test suite: test_firewall_dry_run.sh (95/95) + test_reloadfirewall_errexit.sh</summary>

```text
$ head_sha=ce33b36f30ed5fabb7cab658104e68d33573d8d4
$ cd trees/head/whonix-firewall && CI=true ./tests/test_firewall_dry_run.sh ./test-output && CI=true ./tests/test_reloadfirewall_errexit.sh
./tests/test_firewall_dry_run.sh: =============================================
./tests/test_firewall_dry_run.sh: Whonix Firewall Dry-Run Test Suite
./tests/test_firewall_dry_run.sh: =============================================
./tests/test_firewall_dry_run.sh: Installing firewall files to system paths...
./tests/test_firewall_dry_run.sh: Creating system users...

./tests/test_firewall_dry_run.sh: --- Test: gateway-default ---
./tests/test_firewall_dry_run.sh: PASS: gateway-default: exit 0
./tests/test_firewall_dry_run.sh: PASS: gateway-default: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: gateway-default: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'add table inet filter'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'add table inet nat'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'policy drop'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'iifname lo counter accept'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'oifname lo counter accept'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'ct state established counter accept'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'counter reject'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'redirect to :9040'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'redirect to :5300'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'tcp dport 9050 counter accept'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'tcp dport 9150 counter accept'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'nd-neighbor-solicit'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'add chain inet filter prerouting { type filter hook prerouting priority raw; }'
./tests/test_firewall_dry_run.sh: PASS: gateway-default: contains 'add rule inet filter prerouting .*fib saddr . iif oif missing counter drop'

./tests/test_firewall_dry_run.sh: --- Test: gateway-vpn ---
./tests/test_firewall_dry_run.sh: PASS: gateway-vpn: exit 0
./tests/test_firewall_dry_run.sh: PASS: gateway-vpn: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: gateway-vpn: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: gateway-vpn: contains 'oifname tun0 counter accept'

./tests/test_firewall_dry_run.sh: --- Test: gateway-int-tif ---
./tests/test_firewall_dry_run.sh: PASS: gateway-int-tif: exit 0
./tests/test_firewall_dry_run.sh: PASS: gateway-int-tif: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: gateway-int-tif: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: gateway-int-tif: contains 'iifname eth1 fib saddr . iif oif missing counter drop'
./tests/test_firewall_dry_run.sh: PASS: gateway-int-tif: contains 'iifname tun0 fib saddr . iif oif missing counter drop'

./tests/test_firewall_dry_run.sh: --- Test: gateway-timesync ---
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: exit 0
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: contains 'tcp dport 9050 counter reject'
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: correctly omits 'tcp dport 9108 counter reject'
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: correctly omits 'redirect to :9040'
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: contains 'add chain inet filter prerouting { type filter hook prerouting priority raw; }'
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync: contains 'add rule inet filter prerouting .*fib saddr . iif oif missing counter drop'

./tests/test_firewall_dry_run.sh: --- Test: gateway-timesync-sdwdate-ok ---
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync-sdwdate-ok: exit 0
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync-sdwdate-ok: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync-sdwdate-ok: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync-sdwdate-ok: contains 'redirect to :9040'
./tests/test_firewall_dry_run.sh: PASS: gateway-timesync-sdwdate-ok: correctly omits 'tcp dport 9050 counter reject'

./tests/test_firewall_dry_run.sh: --- Test: gateway-no-socks ---
./tests/test_firewall_dry_run.sh: PASS: gateway-no-socks: exit 0
./tests/test_firewall_dry_run.sh: PASS: gateway-no-socks: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: gateway-no-socks: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: gateway-no-socks: contains 'oifname lo counter accept'
./tests/test_firewall_dry_run.sh: PASS: gateway-no-socks: contains 'redirect to :9040'

./tests/test_firewall_dry_run.sh: --- Test: workstation-default ---
./tests/test_firewall_dry_run.sh: PASS: workstation-default: exit 0
./tests/test_firewall_dry_run.sh: PASS: workstation-default: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: workstation-default: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'add table inet filter'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'policy drop'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'oifname lo counter accept'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'ct state established counter accept'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'udp dport 53 counter accept'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'meta l4proto != tcp counter reject'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'counter accept'
./tests/test_firewall_dry_run.sh: PASS: workstation-default: contains 'counter reject'

./tests/test_firewall_dry_run.sh: --- Test: workstation-tunnel ---
./tests/test_firewall_dry_run.sh: PASS: workstation-tunnel: exit 0
./tests/test_firewall_dry_run.sh: PASS: workstation-tunnel: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: workstation-tunnel: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: workstation-tunnel: contains 'oifname tun0 counter accept'
./tests/test_firewall_dry_run.sh: PASS: workstation-tunnel: contains 'counter reject'

./tests/test_firewall_dry_run.sh: --- Test: workstation-timesync ---
./tests/test_firewall_dry_run.sh: PASS: workstation-timesync: exit 0
./tests/test_firewall_dry_run.sh: PASS: workstation-timesync: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: workstation-timesync: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: workstation-timesync: contains 'tcp dport 9050 counter reject'
./tests/test_firewall_dry_run.sh: PASS: workstation-timesync: correctly omits 'tcp dport 9108 counter reject'
./tests/test_firewall_dry_run.sh: PASS: workstation-timesync: correctly omits 'udp dport 53 counter accept'

./tests/test_firewall_dry_run.sh: --- Test: workstation-ip-list ---
./tests/test_firewall_dry_run.sh: PASS: workstation-ip-list: exit 0
./tests/test_firewall_dry_run.sh: PASS: workstation-ip-list: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: workstation-ip-list: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: workstation-ip-list: contains 'ip daddr 198.51.100.1 counter accept'
./tests/test_firewall_dry_run.sh: PASS: workstation-ip-list: contains 'ip daddr 203.0.113.5 counter accept'

./tests/test_firewall_dry_run.sh: --- Test: host-default ---
./tests/test_firewall_dry_run.sh: PASS: host-default: exit 0
./tests/test_firewall_dry_run.sh: PASS: host-default: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: host-default: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'add table inet filter'
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'policy drop'
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'oifname lo counter accept'
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'nd-neighbor-solicit'
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'counter reject'
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'add chain inet filter prerouting { type filter hook prerouting priority raw; }'
./tests/test_firewall_dry_run.sh: PASS: host-default: contains 'add rule inet filter prerouting .*fib saddr . iif oif missing counter drop'

./tests/test_firewall_dry_run.sh: --- Test: host-vpn ---
./tests/test_firewall_dry_run.sh: PASS: host-vpn: exit 0
./tests/test_firewall_dry_run.sh: PASS: host-vpn: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: host-vpn: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: host-vpn: contains 'oifname tun0 counter accept'

./tests/test_firewall_dry_run.sh: --- Test: cli-mode-full ---
./tests/test_firewall_dry_run.sh: PASS: cli-mode-full: exit 0
./tests/test_firewall_dry_run.sh: PASS: cli-mode-full: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: cli-mode-full: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: cli-mode-full: contains 'redirect to :9040'
./tests/test_firewall_dry_run.sh: PASS: cli-mode-full: correctly omits 'tcp dport 9050 counter reject'

./tests/test_firewall_dry_run.sh: --- Test: cli-mode-timesync ---
./tests/test_firewall_dry_run.sh: PASS: cli-mode-timesync: exit 0
./tests/test_firewall_dry_run.sh: PASS: cli-mode-timesync: nft --check passed
./tests/test_firewall_dry_run.sh: PASS: cli-mode-timesync: nft script non-empty
./tests/test_firewall_dry_run.sh: PASS: cli-mode-timesync: contains 'tcp dport 9050 counter reject'
./tests/test_firewall_dry_run.sh: PASS: cli-mode-timesync: correctly omits 'redirect to :9040'

./tests/test_firewall_dry_run.sh: =============================================
./tests/test_firewall_dry_run.sh: Results: 95 passed, 0 failed (14 tests)
./tests/test_firewall_dry_run.sh: Generated nft scripts saved to: ./test-output/
./tests/test_firewall_dry_run.sh: =============================================
./tests/test_reloadfirewall_errexit.sh: PASS: failing firewall: reloadfirewall exits with the captured code 7
./tests/test_reloadfirewall_errexit.sh: PASS: failing firewall: ERROR branch reached
./tests/test_reloadfirewall_errexit.sh: PASS: successful firewall: reloadfirewall exits 0
./tests/test_reloadfirewall_errexit.sh: PASS: successful firewall: OK branch reached
./tests/test_reloadfirewall_errexit.sh: all reloadfirewall regression tests passed
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/logs/unit-ci.log

</details>

Fixes #21

Written with AI assistance.
