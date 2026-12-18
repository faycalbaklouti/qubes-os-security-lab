With IPv6 enabled, firewall rules with `proto=tcp`, `proto=udp` or `proto=icmp` don't match IPv6 packets that carry an extension header. A `drop proto=udp` rule followed by `accept` lets such UDP packets out, and an `accept proto=udp dstports=N` rule followed by `drop` blocks them.

`prepare_rules()` emits `ip6 nexthdr <proto>`, which compares only the Next Header field of the fixed IPv6 header. With an 8-byte Destination Options header that field is 60, not 17 or 6. `meta l4proto` matches the transport protocol after the extension headers, like `ip protocol` does for IPv4 and like `network/qubes-ipv6.nft` already does. The commit changes that one line and the expected output of `test_003_prepare_rules6`.

Scope: IPv6 is off unless the `ipv6` feature is set. Sending such packets needs `CAP_NET_RAW` (as a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`), which a default AppVM gives through passwordless sudo. Allow-list rule sets (`accept ...` then `drop`) are not bypassed.

Tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0-4.3.53`) with `ipv6` set, a firewall qube running the released `qubes-core-agent-4.3.48` and then an RPM of `v4.3.48` plus this commit, and `tcpdump` in the qube upstream of the firewall qube. The client sent plain and Destination Options (PadN) UDP and TCP port 80 packets as root:

| Client rules | released 4.3.48 | with this commit |
|---|---|---|
| `drop proto=udp`, `drop proto=tcp dstports=80`, `accept` | 4 passed (all PadN) | 0 |
| `accept proto=tcp dstports=443`, `drop` | 0 | 0 |
| `accept proto=udp dstports=53531`, `drop` | 2 (plain UDP only) | 4 (plain and PadN UDP) |

With 4.3.48 and `drop proto=udp`, the generated rule and a packet that passed it:

```text
		ip6 nexthdr udp reject with icmpv6 admin-prohibited
15:06:42.398872 vif96.0 In  IP6 (flowlabel 0x2d308, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 45994 > 53531: [udp sum ok] UDP, length 10
```

`qubesagent/test_firewall.py` passes 22/22 with this commit; with `main`'s `firewall.py` the updated `test_003_prepare_rules6` fails. ICMPv6 rules were not sent live (the unit test covers the generated rule).

<details><summary>Before: released qubes-core-agent 4.3.48</summary>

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

<details><summary>After: 4.3.48 + this commit</summary>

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

<details><summary>Unit tests on main 573c5c05</summary>

```text
$ git log --oneline -2
0392af3 firewall: match IPv6 protocol with meta l4proto
573c5c0 Merge remote-tracking branch 'origin/pr/683'
$ python3 -m unittest qubesagent.test_firewall
Ran 22 tests in 0.075s

OK

## main firewall.py with the updated test_firewall.py
 qubesagent/firewall.py | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)
$ python3 -m unittest qubesagent.test_firewall
FAIL: test_003_prepare_rules6 (qubesagent.test_firewall.TestNftablesWorker.test_003_prepare_rules6)
Ran 22 tests in 0.047s
FAILED (failures=1)
```

</details>

Test record, build scripts and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md

Written with AI assistance.
