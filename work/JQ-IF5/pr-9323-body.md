`qvm-firewall` drops `dst6=::/0` and `dst4=0.0.0.0/0` from a rule, so a rule written for one address family applies to both. In QubesOS/qubes-issues#9323, `qvm-firewall <vm> add --before=0 accept proto=tcp dst6=::/0` above a `drop` rule was meant to allow only IPv6 TCP, but it lets IPv4 TCP out too.

`DstHost.rule` returns `None` for a `/0` prefix, so the rule reaches qubesd without its `dst4=` or `dst6=` part. 51f77d5 skipped `/0` as a no-op check, but it isn't one: `dst4=0.0.0.0/0` limits a rule to IPv4 and `dst6=::/0` to IPv6. qubesd and qubes-firewall already store and enforce `/0` per family (see the nft rules in the After trace), so only the client loses it. Because `qvm-firewall add` and `del` send the whole list back, the skip also strips `/0` from rules stored some other way whenever the list is edited.

This keeps `/0` in `DstHost.rule`. Restoring pre-4.0 backups relied on the skip, because their `firewall.xml` wrote "any host" as `address="0.0.0.0" netmask="0"`. `Core2VM.rule_from_xml_v1` now turns that into a rule with no host, as before.

Tested on Qubes OS 4.3.2 in a nested lab (KSM on at L0), with a dual-stack client, firewall qube and upstream qube, and `tcpdump` on the firewall qube's uplink. Packages built from main require `qubes-core-qrexec >= 4.4.2`, so the live run used this commit cherry-picked onto v4.3.36. The only conflict there is the type annotation on `DstHost.rule`, so the commit can go to release4.3 with that one line adjusted.

| Rule added above `drop` | Stock 4.3.36 | 4.3.36 + this change |
|---|---|---|
| `accept proto=tcp dst6=::/0` | Saved as `action=accept proto=tcp`; IPv6 and IPv4 HTTP both succeed, 10 IPv4 packets on the uplink | Saved as `action=accept proto=tcp dst6=::/0`; IPv6 succeeds, IPv4 is refused, 0 IPv4 packets |
| `accept proto=tcp dst4=0.0.0.0/0` | Not run live (same code path; the unit test fails on main) | IPv4 succeeds, IPv6 is refused, 0 IPv6 packets |

```text
# Stock 4.3.36-1.fc41:
$ qvm-firewall e2e-if5-client --raw list
action=accept proto=tcp
action=drop
IPv4 curl http://198.51.100.10:8080/  -> OK host=198.51.100.10:8080
 [HTTP=200] rc=0
BEFORE_IPV4_TCP_PKTS_ON_ETH0=10

# 4.3.36 + this change:
$ qvm-firewall e2e-if5-client --raw list
action=accept proto=tcp dst6=::/0
action=drop
IPv4 curl http://198.51.100.10:8080/  ->  [HTTP=000]curl: (7) Failed to connect to 198.51.100.10 port 8080 after 2 ms: Could not connect to server
 rc=7
AFTER_DST6_IPV4_TCP_PKTS_ON_ETH0=0
AFTER_DST6_IPV6_TCP_PKTS_ON_ETH0=10
```

A `/32` rule still allows only its host, and `del` and `reset` still work. The three new rule tests fail on main (`None != 'dst4=0.0.0.0/0'`) and pass with this change. The R2 backup restore tests, which import `netmask="0"` rules, pass with `ENABLE_SLOW_TESTS=1` (the R4 ones were skipped in that container because `scrypt` wasn't installed). pylint rates the touched files 10.00/10. Not tested with qubes-mirage-firewall, or with `/0` rules entered in the Qube Settings firewall tab.

Full logs and packet captures: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f72d54be3bc14e36ca439b8ab40834c7ba3d430/proofs/QubesOS__qubes-core-admin-client__firewall-zero-prefix-9323/README.md)

<details><summary>Before: stock 4.3.36-1.fc41, dst6=::/0 (rule list, nft rules, curl, tcpdump on the uplink)</summary>

```text
=== ENVIRONMENT (nested Qubes OS 4.3.2 lab on KVM, KSM on at L0) ===
DATE_UTC=2026-12-13T00:33:15Z
HOSTNAME=dom0 BOOT_ID=d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm -V qubes-core-admin-client python3-qubesadmin: []
qubes-core-agent-networking-4.3.48-1.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
tcpdump-4.99.6-3.fc44.x86_64
e2e-if5-client: ip=10.137.0.26 ip6=fd09:24ef:4179::a89:1a

=== BEFORE: STOCK 4.3.36-1.fc41 — ISSUE #9323 REPRODUCER (dst6=::/0) ===
$ qvm-firewall e2e-if5-client add --before=0 accept proto=tcp dst6=::/0
$ qvm-firewall e2e-if5-client list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     tcp       -        -               -          -       -
1   drop    -     -         -        -               -          -       -
$ qvm-firewall e2e-if5-client --raw list
action=accept proto=tcp
action=drop
--- nftables rules loaded in e2e-if5-fw ---
[ip qubes-firewall]
	chain qbs-10-137-0-26 {
		ip protocol tcp accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
[ip6 qubes-firewall]
	chain qbs-fd09-24ef-4179--a89-1a {
		ip6 nexthdr tcp accept
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
Running as unit: if5-td.service; invocation ID: cb3c8b4df3e54488983a73bb647ca603
--- Traffic probes from e2e-if5-client ---
IPv6 curl http://[2001:db8::10]:8080/ -> OK host=[2001:db8::10]:8080
 [HTTP=200] rc=0
IPv4 curl http://198.51.100.10:8080/  -> OK host=198.51.100.10:8080
 [HTTP=200] rc=0
--- tcpdump capture on e2e-if5-fw upstream eth0 (9323-before.pcap) ---
00:33:21.984006 IP6 fd09:24ef:4179::a89:19.45182 > 2001:db8::10.8080: Flags [S], seq 3826051900, win 64800, options [mss 1440,nop,nop,sackOK,nop,wscale 7], length 0
00:33:21.987709 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45182: Flags [S.], seq 245980089, ack 3826051901, win 64800, options [mss 1440,nop,nop,sackOK,nop,wscale 7], length 0
00:33:21.996072 IP6 fd09:24ef:4179::a89:19.45182 > 2001:db8::10.8080: Flags [.], ack 1, win 507, length 0
00:33:21.996403 IP6 fd09:24ef:4179::a89:19.45182 > 2001:db8::10.8080: Flags [P.], seq 1:84, ack 1, win 507, length 83: HTTP: GET / HTTP/1.1
00:33:22.006334 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45182: Flags [.], ack 84, win 506, length 0
00:33:22.016997 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45182: Flags [P.], seq 1:114, ack 84, win 506, length 113: HTTP: HTTP/1.0 200 OK
00:33:22.017004 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45182: Flags [FP.], seq 114:142, ack 84, win 506, length 28: HTTP
00:33:22.018754 IP6 fd09:24ef:4179::a89:19.45182 > 2001:db8::10.8080: Flags [.], ack 114, win 507, length 0
00:33:22.029370 IP6 fd09:24ef:4179::a89:19.45182 > 2001:db8::10.8080: Flags [F.], seq 84, ack 143, win 507, length 0
00:33:22.041684 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45182: Flags [.], ack 85, win 506, length 0
00:33:22.065674 IP 10.137.0.25.42730 > 198.51.100.10.8080: Flags [S], seq 1629241224, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
00:33:22.068619 IP 198.51.100.10.8080 > 10.137.0.25.42730: Flags [S.], seq 2341763480, ack 1629241225, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
00:33:22.070915 IP 10.137.0.25.42730 > 198.51.100.10.8080: Flags [.], ack 1, win 502, length 0
00:33:22.071765 IP 10.137.0.25.42730 > 198.51.100.10.8080: Flags [P.], seq 1:83, ack 1, win 502, length 82: HTTP: GET / HTTP/1.1
00:33:22.078837 IP 198.51.100.10.8080 > 10.137.0.25.42730: Flags [.], ack 83, win 502, length 0
00:33:22.079019 IP 198.51.100.10.8080 > 10.137.0.25.42730: Flags [P.], seq 1:114, ack 83, win 502, length 113: HTTP: HTTP/1.0 200 OK
00:33:22.079021 IP 198.51.100.10.8080 > 10.137.0.25.42730: Flags [FP.], seq 114:141, ack 83, win 502, length 27: HTTP
00:33:22.081361 IP 10.137.0.25.42730 > 198.51.100.10.8080: Flags [.], ack 114, win 502, length 0
00:33:22.081893 IP 10.137.0.25.42730 > 198.51.100.10.8080: Flags [F.], seq 83, ack 142, win 502, length 0
00:33:22.088446 IP 198.51.100.10.8080 > 10.137.0.25.42730: Flags [.], ack 84, win 502, length 0
BEFORE_IPV4_TCP_PKTS_ON_ETH0=10
BEFORE_IPV6_TCP_PKTS_ON_ETH0=10
```

</details>

<details><summary>After: 4.3.36 + this change, dst6=::/0 and dst4=0.0.0.0/0</summary>

```text
=== INSTALL PATCHED 4.3.36-1.if5.fc41 RPMs ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.if5.fc41  ########################################
qubes-core-admin-client-4.3.36-1.if5.f########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.fc41 ########################################
python3-qubesadmin-4.3.36-1.fc41      ########################################
qubes-core-admin-client-4.3.36-1.if5.fc41.noarch
python3-qubesadmin-4.3.36-1.if5.fc41.noarch
rpm -V qubes-core-admin-client python3-qubesadmin: []

=== AFTER CASE A: dst6=::/0 (ALLOW IPv6 TCP ONLY, BLOCK IPv4) ===
$ qvm-firewall e2e-if5-client add --before=0 accept proto=tcp dst6=::/0
$ qvm-firewall e2e-if5-client list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  ::/0  tcp       -        -               -          -       -
1   drop    -     -         -        -               -          -       -
$ qvm-firewall e2e-if5-client --raw list
action=accept proto=tcp dst6=::/0
action=drop
--- nftables rules loaded in e2e-if5-fw ---
[ip qubes-firewall]
	chain qbs-10-137-0-26 {
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
}
[ip6 qubes-firewall]
	chain qbs-fd09-24ef-4179--a89-1a {
		ip6 nexthdr tcp ip6 daddr ::/0 accept
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
Running as unit: if5-td.service; invocation ID: 8869a989f9fd4b1896fa086b652a7c9b
--- Traffic probes from e2e-if5-client ---
IPv6 curl http://[2001:db8::10]:8080/ -> OK host=[2001:db8::10]:8080
 [HTTP=200] rc=0
IPv4 curl http://198.51.100.10:8080/  ->  [HTTP=000]curl: (7) Failed to connect to 198.51.100.10 port 8080 after 2 ms: Could not connect to server
 rc=7
--- tcpdump capture on e2e-if5-fw upstream eth0 (9323-after-dst6.pcap) ---
00:33:30.236288 IP6 fd09:24ef:4179::a89:19.45184 > 2001:db8::10.8080: Flags [S], seq 1559660333, win 64800, options [mss 1440,nop,nop,sackOK,nop,wscale 7], length 0
00:33:30.240358 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45184: Flags [S.], seq 2007540111, ack 1559660334, win 64800, options [mss 1440,nop,nop,sackOK,nop,wscale 7], length 0
00:33:30.244753 IP6 fd09:24ef:4179::a89:19.45184 > 2001:db8::10.8080: Flags [.], ack 1, win 507, length 0
00:33:30.246713 IP6 fd09:24ef:4179::a89:19.45184 > 2001:db8::10.8080: Flags [P.], seq 1:84, ack 1, win 507, length 83: HTTP: GET / HTTP/1.1
00:33:30.251608 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45184: Flags [.], ack 84, win 506, length 0
00:33:30.252282 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45184: Flags [P.], seq 1:114, ack 84, win 506, length 113: HTTP: HTTP/1.0 200 OK
00:33:30.252623 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45184: Flags [FP.], seq 114:142, ack 84, win 506, length 28: HTTP
00:33:30.255031 IP6 fd09:24ef:4179::a89:19.45184 > 2001:db8::10.8080: Flags [.], ack 114, win 507, length 0
00:33:30.258099 IP6 fd09:24ef:4179::a89:19.45184 > 2001:db8::10.8080: Flags [F.], seq 84, ack 143, win 507, length 0
00:33:30.260995 IP6 2001:db8::10.8080 > fd09:24ef:4179::a89:19.45184: Flags [.], ack 85, win 506, length 0
AFTER_DST6_IPV4_TCP_PKTS_ON_ETH0=0
AFTER_DST6_IPV6_TCP_PKTS_ON_ETH0=10

=== AFTER CASE B: SYMMETRIC dst4=0.0.0.0/0 (ALLOW IPv4 TCP ONLY, BLOCK IPv6) ===
$ qvm-firewall e2e-if5-client del accept proto=tcp dst6=::/0
$ qvm-firewall e2e-if5-client add --before=0 accept proto=tcp dst4=0.0.0.0/0
NO  ACTION  HOST       PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  0.0.0.0/0  tcp       -        -               -          -       -
1   drop    -          -         -        -               -          -       -
action=accept proto=tcp dst4=0.0.0.0/0
action=drop
[ip qubes-firewall]
	chain qbs-10-137-0-26 {
		ip protocol tcp ip daddr 0.0.0.0/0 accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
[ip6 qubes-firewall]
	chain qbs-fd09-24ef-4179--a89-1a {
		reject with icmpv6 admin-prohibited
		reject with icmpv6 admin-prohibited
	}
}
Running as unit: if5-td.service; invocation ID: 1307f3a266ea4c0daceb05aad4e02834
IPv4 curl http://198.51.100.10:8080/  -> OK host=198.51.100.10:8080
 [HTTP=200] rc=0
IPv6 curl http://[2001:db8::10]:8080/ ->  [HTTP=000]curl: (7) Failed to connect to 2001:db8::10 port 8080 after 4 ms: Could not connect to server
 rc=7
00:33:36.948115 IP 10.137.0.25.59478 > 198.51.100.10.8080: Flags [S], seq 827986919, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
00:33:36.952387 IP 198.51.100.10.8080 > 10.137.0.25.59478: Flags [S.], seq 2497540276, ack 827986920, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
00:33:36.955115 IP 10.137.0.25.59478 > 198.51.100.10.8080: Flags [.], ack 1, win 502, length 0
00:33:36.955763 IP 10.137.0.25.59478 > 198.51.100.10.8080: Flags [P.], seq 1:83, ack 1, win 502, length 82: HTTP: GET / HTTP/1.1
00:33:36.959841 IP 198.51.100.10.8080 > 10.137.0.25.59478: Flags [.], ack 83, win 502, length 0
00:33:36.959994 IP 198.51.100.10.8080 > 10.137.0.25.59478: Flags [P.], seq 1:114, ack 83, win 502, length 113: HTTP: HTTP/1.0 200 OK
00:33:36.959995 IP 198.51.100.10.8080 > 10.137.0.25.59478: Flags [FP.], seq 114:141, ack 83, win 502, length 27: HTTP
00:33:36.961994 IP 10.137.0.25.59478 > 198.51.100.10.8080: Flags [.], ack 114, win 502, length 0
00:33:36.962695 IP 10.137.0.25.59478 > 198.51.100.10.8080: Flags [F.], seq 83, ack 142, win 502, length 0
00:33:36.964203 IP 198.51.100.10.8080 > 10.137.0.25.59478: Flags [.], ack 84, win 502, length 0
AFTER_DST4_IPV4_TCP_PKTS_ON_ETH0=10
AFTER_DST4_IPV6_TCP_PKTS_ON_ETH0=0
```

</details>

<details><summary>Regression: /32 rule, del, reset, then stock RPMs restored</summary>

```text
=== NORMAL-USE REGRESSION: SPECIFIC HOST CIDR 198.51.100.10/32 + DEL + RESET ===
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  198.51.100.10/32  tcp       8080     -               -          -       -
1   drop    -                 -         -        -               -          -       -
Allowed 198.51.100.10:8080 -> OK host=198.51.100.10:8080
 [HTTP=200] rc=0
Blocked 198.51.100.11:8080 ->  [HTTP=000] rc=7
curl: (7) Failed to connect to 198.51.100.11 port 8080 after 2 ms: Could not connect to server
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
=== RESTORE STOCK 4.3.36-1.fc41 RPMs & VERIFY rpm -V ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
python3-qubesadmin-4.3.36-1.fc41      ########################################
qubes-core-admin-client-4.3.36-1.fc41 ########################################
Cleaning up / removing...
qubes-core-admin-client-4.3.36-1.if5.f########################################
python3-qubesadmin-4.3.36-1.if5.fc41  ########################################
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm -V after restore: []
```

</details>

<details><summary>Unit tests and pylint (passing per-test lines and warnings omitted; full output in the proof folder)</summary>

```text
=== PRE-FIX UNIT TEST RUN (origin/main 9bd168a0) ===
test_003a_ipv4_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_003a_ipv4_zero_prefixlen) ... FAIL
test_012a_ipv6_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_012a_ipv6_zero_prefixlen) ... FAIL
test_012_add_zero_prefix_family (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_012_add_zero_prefix_family) ... FAIL
[65 passing or expected-failure test lines omitted]

======================================================================
FAIL: test_003a_ipv4_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_003a_ipv4_zero_prefixlen)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/work/qubesadmin/tests/firewall.py", line 121, in test_003a_ipv4_zero_prefixlen
    self.assertEqual(instance.rule, 'dst4=0.0.0.0/0')
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: None != 'dst4=0.0.0.0/0'

======================================================================
FAIL: test_012a_ipv6_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_012a_ipv6_zero_prefixlen)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/work/qubesadmin/tests/firewall.py", line 179, in test_012a_ipv6_zero_prefixlen
    self.assertEqual(instance.rule, 'dst6=::/0')
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: None != 'dst6=::/0'

======================================================================
FAIL: test_012_add_zero_prefix_family (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_012_add_zero_prefix_family)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/work/qubesadmin/tests/tools/qvm_firewall.py", line 246, in test_012_add_zero_prefix_family
    qubesadmin.tools.qvm_firewall.main(
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^
        ['test-vm', 'add', '--before=0', 'accept', 'proto=tcp',
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            'dst6=::/0'],
            ^^^^^^^^^^^^^
        app=self.app
        ^^^^^^^^^^^^
    )
    ^
  File "/work/qubesadmin/tools/qvm_firewall.py", line 204, in main
    rules_add(vm, args)
    ~~~~~~~~~^^^^^^^^^^
  File "/work/qubesadmin/tools/qvm_firewall.py", line 186, in rules_add
    vm.firewall.save_rules()
    ~~~~~~~~~~~~~~~~~~~~~~^^
  File "/work/qubesadmin/firewall.py", line 458, in save_rules
    self.vm.qubesd_call(None, 'admin.vm.firewall.Set',
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload=(''.join('{}\n'.format(rule.rule)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            for rule in rules)).encode('ascii'))
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/work/qubesadmin/base.py", line 107, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/work/qubesadmin/tests/__init__.py", line 202, in qubesd_call
    raise AssertionError('Unexpected call {!r}'.format(call_key))
AssertionError: Unexpected call ('test-vm', 'admin.vm.firewall.Set', None, b'action=accept proto=tcp\naction=drop\n')

----------------------------------------------------------------------
Ran 68 tests in 0.013s

FAILED (failures=3, expected failures=2)


=== HEAD 75080fe1740ca4ec5cb7aa2b5dbde23926ac77d8 ===
$ PYTHONPATH=test-packages:. python3 -m unittest qubesadmin/tests/firewall.py qubesadmin/tests/tools/qvm_firewall.py -v
[69 passing or expected-failure test lines omitted]
----------------------------------------------------------------------
Ran 69 tests in 0.013s
OK (expected failures=2)
$ HOME=/home/user USER=user ENABLE_SLOW_TESTS=1 PYTHONPATH=test-packages:. python3 -m unittest qubesadmin/tests/backup/backupcompatibility.py -v
test_000_qubes_xml_r2 (qubesadmin.tests.backup.backupcompatibility.TC_00_QubesXML.test_000_qubes_xml_r2) ... ok
test_010_qubes_xml_r4 (qubesadmin.tests.backup.backupcompatibility.TC_00_QubesXML.test_010_qubes_xml_r4) ... ok
test_210_r2 (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_210_r2) ...
[6 warning lines omitted]
ok
test_220_r2_encrypted (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_220_r2_encrypted) ...
[149 warning lines omitted]
ok
test_230_r2_uncompressed (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r2_uncompressed) ...
[6 warning lines omitted]
ok
test_230_r4 (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4) ... skipped 'scrypt not installed'
test_230_r4_compressed (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_compressed) ... skipped 'scrypt not installed'
test_230_r4_custom_compression (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_custom_compression) ... skipped 'scrypt not installed'
test_230_r4_optional_compression (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_optional_compression) ... skipped 'scrypt not installed'
test_230_r4_uncommon_compression (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_uncommon_compression) ... skipped 'scrypt not installed'
test_230_r4_uncommon_compression_forced (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_uncommon_compression_forced) ... skipped 'scrypt not installed'
test_300_r4_no_space (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_300_r4_no_space) ... skipped 'scrypt not installed'
test_210_r2 (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_210_r2) ...
[6 warning lines omitted]
ok
test_220_r2_encrypted (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_220_r2_encrypted) ...
[149 warning lines omitted]
ok
test_230_r2_uncompressed (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r2_uncompressed) ...
[6 warning lines omitted]
ok
test_230_r4 (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r4) ... skipped 'scrypt not installed'
test_230_r4_compressed (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r4_compressed) ... skipped 'scrypt not installed'
test_230_r4_custom_compression (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r4_custom_compression) ... skipped 'scrypt not installed'
test_230_r4_optional_compression (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r4_optional_compression) ... skipped 'scrypt not installed'
test_230_r4_uncommon_compression (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r4_uncommon_compression) ... skipped 'scrypt not installed'
test_230_r4_uncommon_compression_forced (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r4_uncommon_compression_forced) ... skipped 'scrypt not installed'
test_300_r4_no_space (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_300_r4_no_space) ... skipped 'scrypt not installed'
----------------------------------------------------------------------
Ran 22 tests in 13.090s
OK (skipped=14)
$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin/firewall.py qubesadmin/backup/core2.py qubesadmin/tests/firewall.py qubesadmin/tests/tools/qvm_firewall.py
[pylint statistics report omitted]
Your code has been rated at 10.00/10
```

</details>

Fixes QubesOS/qubes-issues#9323

Written with AI assistance.
