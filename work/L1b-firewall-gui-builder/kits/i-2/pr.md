Title: firewall: match IPv6 protocol with meta l4proto [bug:low]

IPv6 `qvm-firewall` rules with `proto=` don't match packets that carry an IPv6 extension header. `ip6 nexthdr` only reads the fixed IPv6 header, so a qube can add a Destination Options header and get past rules like `drop proto=udp` or `drop proto=tcp dstports=80` that come before an `accept`. This uses `meta l4proto` instead, which `network/qubes-ipv6.nft` already uses.

Only net qubes with the `ipv6` feature are affected, and only rule lists of the "drop this, then accept" kind. Allow-lists that end in `drop` already block these packets. Setting the header needs root in the qube.

Tested on a bare-metal Qubes OS 4.3 system (qubes-core-agent-networking 4.3.48, nftables 1.1.6, fedora-44-xfce). The setup is client qube -> net qube with `ipv6` and `qubes-firewall` -> a second net qube that counts the UDP packets reaching it. Client rules were `drop proto=udp`, then `accept`. The fix was applied to the installed `firewall.py`, which matched `main` byte for byte. Full record: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a2d096a0c060caea4774f7903480d92276a06fe/proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md).

| UDP packet from the client | stock | with this PR |
|---|---|---|
| plain | 0 | 0 |
| with a Destination Options header | **1** | 0 |
| either, with only an `accept` rule | 1 | 1 |

The generated rule changes from `ip6 nexthdr udp` (bytecode `payload load 1b @ network header + 6`) to `meta l4proto udp` (`meta load l4proto`).

`qubesagent/test_firewall.py` passes (22 tests; `test_003_prepare_rules6` updated). The generated rules also load with nft 1.0.6 (Debian 12), 1.1.3 (Debian 13), 1.0.9 (Fedora 41) and 1.1.1 (Fedora 42). The commit cherry-picks cleanly to `release4.3` and doesn't conflict with #704, #705, #710 or #711.

<details><summary>Environment</summary>

```

### environment
host boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
Sat Dec 12 03:14:11 PM UTC 2026
qubes-core-agent-networking-4.3.48-1.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
net qube firewall.py: /usr/lib/python3.14/site-packages/qubesagent/firewall.py md5 afb7ff8bb317bc5d9b07bda09a6d7b70
(upstream main 573c5c0 and release4.3 firewall.py md5: afb7ff8bb317bc5d9b07bda09a6d7b70)
client: 10.137.0.11 fd09:24ef:4179::a89:b  net qube: 10.137.0.10 fd09:24ef:4179::a89:a
$ nft list table inet l1b  (in e2e-l1b-up)
table inet l1b {
	counter u4 {
		packets 0 bytes 0
	}

	counter u6plain {
		packets 0 bytes 0
	}

	counter u6ext {
		packets 0 bytes 0
	}

	chain pre {
		type filter hook prerouting priority -500; policy accept;
		iifname "vif*" udp dport 9998 counter name "u4"
		iifname "vif*" udp dport 9996 counter name "u6plain"
		iifname "vif*" udp dport 9997 counter name "u6ext"
	}
}
```

</details>

<details><summary>Before: stock firewall.py (live run)</summary>

```
### B: IPv6 drop proto=udp vs a Destination Options header
stock firewall.py restored: md5 afb7ff8bb317bc5d9b07bda09a6d7b70
$ ip -6 addr show dev eth0; ip -6 route  (in e2e-l1b-cl)
eth0             UP             fd09:24ef:4179::a89:b/128 fe80::216:3eff:fe5e:6c00/64 
fd09:24ef:4179::a89:a dev eth0 metric 1024 pref medium
fd09:24ef:4179::a89:b dev eth0 proto kernel metric 256 pref medium
fe80::/64 dev eth0 proto kernel metric 256 pref medium
default via fd09:24ef:4179::a89:a dev eth0 metric 1024 onlink pref medium
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
RESULT [stock] rule accept                      plain UDP got out: 1, UDP with Destination Options got out: 1
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       -        -               -          -       -
1   accept  -     -         -        -               -          -       -
$ nft list table ip6 qubes-firewall | grep 'reject with'  (in e2e-l1b-fw)
		ip6 nexthdr udp reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
$ nft --debug=netlink list table ip6 qubes-firewall | grep -B1 -A1 'cmp eq reg 1 0x00000011'  (in e2e-l1b-fw)
ip6 qubes-firewall qbs-fd09-24ef-4179--a89-b 25
  [ payload load 1b @ network header + 6 => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
RESULT [stock] rules drop proto=udp, accept     plain UDP got out: 0, UDP with Destination Options got out: 1
```

</details>

<details><summary>After: with this change (live run)</summary>

```
$ diff -u firewall.py.stock firewall.py  (in e2e-l1b-fw)
--- /root/firewall.py.stock	2026-12-12 15:14:35.952840215 +0000
+++ /usr/lib/python3.14/site-packages/qubesagent/firewall.py	2026-12-12 15:14:51.702203308 +0000
@@ -546,7 +546,7 @@
                 elif family == 6:
                     proto = 'icmpv6' if rule['proto'] == 'icmp' \
                         else rule['proto']
-                    nft_rule += ' ip6 nexthdr {}'.format(proto)
+                    nft_rule += ' meta l4proto {}'.format(proto)
 
             if 'dst4' in rule:
                 nft_rule += ' ip daddr {}'.format(rule['dst4'])
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
RESULT [fix] rule accept                        plain UDP got out: 1, UDP with Destination Options got out: 1
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       -        -               -          -       -
1   accept  -     -         -        -               -          -       -
$ nft list table ip6 qubes-firewall | grep 'reject with'  (in e2e-l1b-fw)
		meta l4proto udp reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
$ nft --debug=netlink list table ip6 qubes-firewall | grep -B1 -A1 'cmp eq reg 1 0x00000011'  (in e2e-l1b-fw)
ip6 qubes-firewall qbs-fd09-24ef-4179--a89-b 26
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
RESULT [fix] rules drop proto=udp, accept       plain UDP got out: 0, UDP with Destination Options got out: 0

### done Sat Dec 12 03:15:06 PM UTC 2026
```

</details>

<details><summary>TCP and ICMPv6 rules too: rules from prepare_rules() in network namespaces, nft 1.0.9</summary>

```
main:
    ip6 nexthdr udp reject with icmpv6 type admin-prohibited
    ip6 nexthdr tcp tcp dport 80 reject with icmpv6 type admin-prohibited
    ip6 nexthdr icmpv6 icmpv6 type 128 reject with icmpv6 type admin-prohibited
plain    packets reaching the outside: {'udp9999': 0, 'tcp80': 0, 'echo': 0}
dstopts  packets reaching the outside: {'udp9999': 1, 'tcp80': 1, 'echo': 1}
		ip6 nexthdr udp reject with icmpv6 admin-prohibited
RESULT: FAIL (3 packet(s) passed drop rules)

this branch:
    meta l4proto udp reject with icmpv6 type admin-prohibited
    meta l4proto tcp tcp dport 80 reject with icmpv6 type admin-prohibited
    meta l4proto icmpv6 icmpv6 type 128 reject with icmpv6 type admin-prohibited
plain    packets reaching the outside: {'udp9999': 0, 'tcp80': 0, 'echo': 0}
dstopts  packets reaching the outside: {'udp9999': 0, 'tcp80': 0, 'echo': 0}
		meta l4proto udp reject with icmpv6 admin-prohibited
RESULT: PASS (nothing leaked)
```

</details>

<details><summary>Unit tests: main with the updated test_firewall.py, then this branch</summary>

```
# main 573c5c057134b6966c2d507e671d7f55dfbd5e1b + test_firewall.py from the fix (only the expected strings differ)
            '    meta l4proto icmpv6 icmpv6 type 128 reject with icmpv6 type '
            'admin-prohibited\n'
            '    reject with icmpv6 type admin-prohibited\n'
            '  }\n'
            '}\n'
        )
        ret = self.obj.prepare_rules('chain', rules, 6)
>       self.assertEqual(ret[0], expected_nft)
E       AssertionError: 'flus[179 chars]n    ip6 nexthdr tcp ip6 daddr a::b/128 tcp dp[403 chars]n}\n' != 'flus[179 chars]n    meta l4proto tcp ip6 daddr a::b/128 tcp d[407 chars]n}\n'
E       Diff is 1102 characters long. Set self.maxDiff to None to see it.

qubesagent/test_firewall.py:294: AssertionError
=========================== short test summary info ============================
FAILED qubesagent/test_firewall.py::TestNftablesWorker::test_003_prepare_rules6
1 failed, 21 passed in 0.52s

# fix branch
============================== 22 passed in 0.11s ==============================
```

</details>

<details><summary>nft userspace in Debian 12/13 and Fedora 41/42 templates</summary>

```
=== debian:bookworm
nftables v1.0.6 (Lester Gooch #5)
LOAD-OK
table ip6 qubes-firewall {
	chain qbs-fd09-24ef-4179--a89-a {
		meta l4proto udp reject with icmpv6 admin-prohibited
		tcp dport 80 reject with icmpv6 admin-prohibited
		icmpv6 type echo-request reject with icmpv6 admin-prohibited
		accept
	}
}
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000006 ]
  [ cmp eq reg 1 0x00005000 ]
=== debian:trixie
nftables v1.1.3 (Commodore Bullmoose #4)
LOAD-OK
table ip6 qubes-firewall {
	chain qbs-fd09-24ef-4179--a89-a {
		meta l4proto udp reject with icmpv6 admin-prohibited
		tcp dport 80 reject with icmpv6 admin-prohibited
		icmpv6 type echo-request reject with icmpv6 admin-prohibited
		accept
	}
}
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000006 ]
  [ cmp eq reg 1 0x00005000 ]
=== registry.fedoraproject.org/fedora:41
nftables v1.0.9 (Old Doc Yak #3)
LOAD-OK
table ip6 qubes-firewall {
	chain qbs-fd09-24ef-4179--a89-a {
		meta l4proto udp reject with icmpv6 admin-prohibited
		tcp dport 80 reject with icmpv6 admin-prohibited
		icmpv6 type echo-request reject with icmpv6 admin-prohibited
		accept
	}
}
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000006 ]
  [ cmp eq reg 1 0x00005000 ]
=== registry.fedoraproject.org/fedora:42
nftables v1.1.1 (Commodore Bullmoose #2)
LOAD-OK
table ip6 qubes-firewall {
	chain qbs-fd09-24ef-4179--a89-a {
		meta l4proto udp reject with icmpv6 admin-prohibited
		tcp dport 80 reject with icmpv6 admin-prohibited
		icmpv6 type echo-request reject with icmpv6 admin-prohibited
		accept
	}
}
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
  [ meta load l4proto => reg 1 ]
  [ cmp eq reg 1 0x00000006 ]
  [ cmp eq reg 1 0x00005000 ]
```

</details>

Written with AI assistance.
