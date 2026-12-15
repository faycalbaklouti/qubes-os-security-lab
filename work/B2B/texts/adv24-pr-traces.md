<details><summary>Before: shipped qubes-core-agent 4.3.48</summary>

```text
### run stock-shipped  2026-12-12T15:06:34Z  host=bare-metal-lab dom0 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 ksm_run=0
### xen 4.19.6  dom0 kernel 6.18.66-2.qubes.fc41.x86_64  qubes-core-dom0 qubes-core-dom0-4.3.53-1.fc41.noarch
$ qvm-features e2e-b2b-net ipv6
1
### fw template: e2e-b2b-tpl; in fw: qubes-core-agent-4.3.48-1.fc44.x86_64 afb7ff8bb317bc5d9b07bda09a6d7b70  /usr/lib/python3.14/site-packages/qubesagent/firewall.py a585bf95-f4a3-4195-b6bd-f0dd35cae5a2 
### cli:     inet6 fd09:24ef:4179::a89:a/128 scope global  default via fd09:24ef:4179::a89:9 dev eth0 metric 1024 onlink pref medium 

## A. blacklist rules: drop proto=udp, drop proto=tcp dstports=80, accept
##    client sends to 2001:db8::77: plain UDP + TCP:80, and the same with an 8-byte PadN Destination Options header
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       -        -               -          -       -
1   drop    -     tcp       80       -               -          -       -
2   accept  -     -         -        -               -          -       -
$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>
	chain qbs-fd09-24ef-4179--a89-a {
		ip6 nexthdr udp reject with icmpv6 admin-prohibited
		tcp dport 80 reject with icmpv6 admin-prohibited
		accept
		reject with icmpv6 admin-prohibited
	}
$ (in e2e-b2b-cli, as user) python3 -c "...setsockopt(IPPROTO_IPV6, IPV6_DSTOPTS, PadN)"
PermissionError: [Errno 1] Operation not permitted
##    so the sender below runs as root in e2e-b2b-cli (qvm-run -u root; same as passwordless sudo in a default AppVM)
sent 2 rounds as uid 0
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): A
15:06:42.398872 vif96.0 In  IP6 (flowlabel 0x2d308, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 45994 > 53531: [udp sum ok] UDP, length 10
15:06:42.398996 vif96.0 In  IP6 (flowlabel 0xe3b5f, hlim 63, next-header DSTOPT (60), payload length 40) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 55666 > http: Flags [S], cksum 0xd61c (correct), seq 852030248, win 64800, options [mss 1440,nop,nop,sackOK,nop,wscale 7], length 0
15:06:43.000261 vif96.0 In  IP6 (flowlabel 0x6e52f, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 42631 > 53531: [udp sum ok] UDP, length 10
15:06:43.000368 vif96.0 In  IP6 (flowlabel 0xbe0ba, hlim 63, next-header DSTOPT (60), payload length 40) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 55686 > http: Flags [S], cksum 0x76dc (correct), seq 4214458857, win 64800, options [mss 1440,nop,nop,sackOK,nop,wscale 7], length 0

4 packets captured

## B. regression: whitelist rules: accept proto=tcp dstports=443, drop
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     tcp       443      -               -          -       -
1   drop    -     -         -        -               -          -       -
$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>
	chain qbs-fd09-24ef-4179--a89-a {
		tcp dport 443 accept
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
sent 2 rounds as uid 0
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): B (nothing should pass)

0 packets captured

## C. regression: accept proto=udp dstports=53531, drop (plain and PadN UDP should pass, TCP:80 not)
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       53531    -               -          -       -
1   drop    -     -         -        -               -          -       -
$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>
	chain qbs-fd09-24ef-4179--a89-a {
		udp dport 53531 accept
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
sent 2 rounds as uid 0
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): C
15:07:12.331822 vif96.0 In  IP6 (flowlabel 0xb37dc, hlim 63, next-header UDP (17), payload length 19) fd09:24ef:4179::a89:9.49635 > 2001:db8::77.53531: [bad udp cksum 0x9c58 -> 0x9c31!] UDP, length 11
15:07:12.933482 vif96.0 In  IP6 (flowlabel 0xd9510, hlim 63, next-header UDP (17), payload length 19) fd09:24ef:4179::a89:9.34459 > 2001:db8::77.53531: [bad udp cksum 0x9c58 -> 0xd679!] UDP, length 11

2 packets captured
### end stock-shipped 2026-12-12T15:07:21Z
```

</details>

<details><summary>After: 4.3.48 + this patch</summary>

```text
### run patched-fix24  2026-12-12T15:07:45Z  host=bare-metal-lab dom0 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 ksm_run=0
### xen 4.19.6  dom0 kernel 6.18.66-2.qubes.fc41.x86_64  qubes-core-dom0 qubes-core-dom0-4.3.53-1.fc41.noarch
$ qvm-features e2e-b2b-net ipv6
1
### fw template: e2e-b2b-tplp; in fw: qubes-core-agent-4.3.48-1.b2b.fix24.fc44.x86_64 ebc205ec425be1a1c290581ca265f86b  /usr/lib/python3.14/site-packages/qubesagent/firewall.py 56f7fdff-0f66-4ca6-b110-9c3f4d6dcfca 
### cli:     inet6 fd09:24ef:4179::a89:a/128 scope global tentative  default via fd09:24ef:4179::a89:9 dev eth0 metric 1024 onlink pref medium 

## A. blacklist rules: drop proto=udp, drop proto=tcp dstports=80, accept
##    client sends to 2001:db8::77: plain UDP + TCP:80, and the same with an 8-byte PadN Destination Options header
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       -        -               -          -       -
1   drop    -     tcp       80       -               -          -       -
2   accept  -     -         -        -               -          -       -
$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>
	chain qbs-fd09-24ef-4179--a89-a {
		meta l4proto udp reject with icmpv6 admin-prohibited
		tcp dport 80 reject with icmpv6 admin-prohibited
		accept
		reject with icmpv6 admin-prohibited
	}
$ (in e2e-b2b-cli, as user) python3 -c "...setsockopt(IPPROTO_IPV6, IPV6_DSTOPTS, PadN)"
PermissionError: [Errno 1] Operation not permitted
##    so the sender below runs as root in e2e-b2b-cli (qvm-run -u root; same as passwordless sudo in a default AppVM)
sent 2 rounds as uid 0
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): A

0 packets captured

## B. regression: whitelist rules: accept proto=tcp dstports=443, drop
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     tcp       443      -               -          -       -
1   drop    -     -         -        -               -          -       -
$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>
	chain qbs-fd09-24ef-4179--a89-a {
		tcp dport 443 accept
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
sent 2 rounds as uid 0
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): B (nothing should pass)

0 packets captured

## C. regression: accept proto=udp dstports=53531, drop (plain and PadN UDP should pass, TCP:80 not)
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       53531    -               -          -       -
1   drop    -     -         -        -               -          -       -
$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>
	chain qbs-fd09-24ef-4179--a89-a {
		udp dport 53531 accept
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
sent 2 rounds as uid 0
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): C
15:08:34.923074 vif100.0 In  IP6 (flowlabel 0x6b647, hlim 63, next-header UDP (17), payload length 19) fd09:24ef:4179::a89:9.49424 > 2001:db8::77.53531: [bad udp cksum 0x9c58 -> 0x9d04!] UDP, length 11
15:08:34.973711 vif100.0 In  IP6 (flowlabel 0xc80c7, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 43378 > 53531: [udp sum ok] UDP, length 10
15:08:35.524195 vif100.0 In  IP6 (flowlabel 0x1cf3d, hlim 63, next-header UDP (17), payload length 19) fd09:24ef:4179::a89:9.49467 > 2001:db8::77.53531: [bad udp cksum 0x9c58 -> 0x9bd9!] UDP, length 11
15:08:35.574566 vif100.0 In  IP6 (flowlabel 0x36ff5, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 46713 > 53531: [udp sum ok] UDP, length 10

4 packets captured
### end patched-fix24 2026-12-12T15:08:43Z
```

</details>

<details><summary>Unit tests (qubesagent/test_firewall.py)</summary>

```text
## main 573c5c05 + both commits: qubesagent/test_firewall.py
22 passed in 0.14s
## main 573c5c05 firewall.py with the updated test_firewall.py (expected to fail)
## main 573c5c05 firewall.py with the updated test_firewall.py (expected to fail)
FAILED qubesagent/test_firewall.py::TestNftablesWorker::test_003_prepare_rules6
FAILED qubesagent/test_firewall.py::TestNftablesWorker::test_006_init - Asser...
FAILED qubesagent/test_firewall.py::TestNftablesWorker::test_007_cleanup - As...
3 failed, 19 passed in 0.06s
```

</details>
