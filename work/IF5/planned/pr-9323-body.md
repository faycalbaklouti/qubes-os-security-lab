Adding an IPv6-only or IPv4-only `/0` rule with `qvm-firewall` (for example `qvm-firewall <vm> add --before=0 accept proto=tcp dst6=::/0` above a `drop` rule) silently drops the address-family match and allows TCP over both IPv4 and IPv6 instead (`QubesOS/qubes-issues#9323`).

`qubesadmin.firewall.DstHost.rule` treats any `prefixlen == 0` entry as a no-op and returns `None`, so `admin.vm.firewall.Set` receives `action=accept proto=tcp` without `dst6=::/0` or `dst4=0.0.0.0/0`. That shortcut dates back to Qubes R2/R3 backup import (`51f77d5834cb`), where pre-4.0 IPv4-only `firewall.xml` encoded an unrestricted host as `address="0.0.0.0" netmask="0"`. In dual-stack Qubes 4.x, `qubesd` (`qubes.firewall`) and `qubes-firewall` (`qubesagent.firewall`) both use `dst4=` vs `dst6=` to scope a rule to one address family.

Keep `dst4=0.0.0.0/0` and `dst6=::/0` in `DstHost.rule`, and handle `netmask="0"` directly in `Core2VM.rule_from_xml_v1` so pre-4.0 backup imports still translate `0.0.0.0/0` to an unrestricted host.

Tested on Qubes OS 4.3.2 (nested lab under KVM, KSM on at L0; Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41`, `qubes-core-agent-networking-4.3.48-1.fc44`, `nftables-1.1.6`) across a dual-stack 3-qube chain (`client -> firewall-vm -> upstream-vm` with `ipv6=1`) using the stock `4.3.36-1.fc41` RPMs and `4.3.36` plus this change built and installed as dom0 RPMs (`main` packages require `qubes-core-qrexec >= 4.4.2`, so the live run built the cherry-pick on `v4.3.36`).

| Check | Stock `4.3.36` | `4.3.36` + this commit |
|---|---|---|
| `qvm-firewall <vm> add --before=0 accept proto=tcp dst6=::/0` | `action=accept proto=tcp` (`HOST` `-` in `list`) | `action=accept proto=tcp dst6=::/0` (`HOST` `::/0` in `list`) |
| `dst6=::/0` traffic (`tcpdump` on `firewall-vm` `eth0`) | IPv6 HTTP `200` (`10` pkts) and IPv4 HTTP `200` (`10` IPv4 pkts forwarded) | IPv6 HTTP `200` (`10` pkts); IPv4 rejected (`0` IPv4 pkts forwarded) |
| `dst4=0.0.0.0/0` traffic (`tcpdump` on `firewall-vm` `eth0`) | Drops `dst4=0.0.0.0/0` (`action=accept proto=tcp`) | IPv4 HTTP `200` (`10` pkts); IPv6 rejected (`0` IPv6 pkts forwarded) |

Key lines from the live run on `dst6=::/0`:

```text
# Stock 4.3.36-1.fc41:
$ qvm-firewall e2e-if5-client --raw list
action=accept proto=tcp
action=drop
IPv4 curl http://198.51.100.10:8080/  -> OK host=198.51.100.10:8080 [HTTP=200] rc=0
BEFORE_IPV4_TCP_PKTS_ON_ETH0=10

# 4.3.36 + this commit:
$ qvm-firewall e2e-if5-client --raw list
action=accept proto=tcp dst6=::/0
action=drop
IPv6 curl http://[2001:db8::10]:8080/ -> OK host=[2001:db8::10]:8080 [HTTP=200] rc=0
IPv4 curl http://198.51.100.10:8080/  ->  [HTTP=000]curl: (7) Failed to connect ... rc=7
AFTER_DST6_IPV4_TCP_PKTS_ON_ETH0=0
AFTER_DST6_IPV6_TCP_PKTS_ON_ETH0=10
```

Specific `/32` CIDR rules (`198.51.100.10/32` allowed, `198.51.100.11` rejected), `qvm-firewall del`, `qvm-firewall reset`, `69` firewall/CLI unit tests, all `22` `backupcompatibility` tests (`ENABLE_SLOW_TESTS=1`), and `pylint` (`10.00/10`) pass. Not tested against `qubes-mirage-firewall` or the Qube Settings Firewall GUI tab. Full logs and `.pcap` captures: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f72d54be3bc14e36ca439b8ab40834c7ba3d430/proofs/QubesOS__qubes-core-admin-client__firewall-zero-prefix-9323/README.md)

<details>
<summary>Before: stock 4.3.36-1.fc41 RPMs and eth0 tcpdump</summary>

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

<details>
<summary>After: 4.3.36 + fix RPMs (dst6=::/0 and dst4=0.0.0.0/0) and eth0 tcpdump</summary>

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

<details>
<summary>Regression check (/32 CIDR, del, reset) and stock RPM restore</summary>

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

<details>
<summary>Unit tests (pre-fix failure, post-fix firewall + slow backupcompatibility) and pylint</summary>

```text
=== PRE-FIX UNIT TEST RUN (origin/main 9bd168a0) ===
test_000_accept_allowed (qubesadmin.tests.firewall.TC_00_RuleChoice.test_000_accept_allowed) ... ok
test_001_value_list (qubesadmin.tests.firewall.TC_00_RuleChoice.test_001_value_list) ... ok
test_010_reject_others (qubesadmin.tests.firewall.TC_00_RuleChoice.test_010_reject_others) ... ok
test_000_allowed_values (qubesadmin.tests.firewall.TC_01_Action.test_000_allowed_values) ... ok
test_001_rule (qubesadmin.tests.firewall.TC_01_Action.test_001_rule) ... ok
test_000_hostname (qubesadmin.tests.firewall.TC_02_DstHost.test_000_hostname) ... ok
test_001_ipv4 (qubesadmin.tests.firewall.TC_02_DstHost.test_001_ipv4) ... ok
test_002_ipv4_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_002_ipv4_prefixlen) ... ok
test_003_ipv4_parse_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_003_ipv4_parse_prefixlen) ... ok
test_003a_ipv4_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_003a_ipv4_zero_prefixlen) ... FAIL
test_004_ipv4_invalid_prefix (qubesadmin.tests.firewall.TC_02_DstHost.test_004_ipv4_invalid_prefix) ... ok
test_005_ipv4_reject_shortened (qubesadmin.tests.firewall.TC_02_DstHost.test_005_ipv4_reject_shortened) ... ok
test_006_ipv4_invalid_addr (qubesadmin.tests.firewall.TC_02_DstHost.test_006_ipv4_invalid_addr) ... ok
test_007_ipv4_invalid_network (qubesadmin.tests.firewall.TC_02_DstHost.test_007_ipv4_invalid_network) ... expected failure
test_010_ipv6 (qubesadmin.tests.firewall.TC_02_DstHost.test_010_ipv6) ... ok
test_011_ipv6_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_011_ipv6_prefixlen) ... ok
test_012_ipv6_parse_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_012_ipv6_parse_prefixlen) ... ok
test_012a_ipv6_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_012a_ipv6_zero_prefixlen) ... FAIL
test_013_ipv6_invalid_prefix (qubesadmin.tests.firewall.TC_02_DstHost.test_013_ipv6_invalid_prefix) ... ok
test_014_ipv6_invalid_addr (qubesadmin.tests.firewall.TC_02_DstHost.test_014_ipv6_invalid_addr) ... ok
test_015_ipv6_invalid_network (qubesadmin.tests.firewall.TC_02_DstHost.test_015_ipv6_invalid_network) ... expected failure
test_020_invalid_hostname (qubesadmin.tests.firewall.TC_02_DstHost.test_020_invalid_hostname) ... ok
test_000_allowed_values (qubesadmin.tests.firewall.TC_02_Proto.test_000_allowed_values) ... ok
test_001_rule (qubesadmin.tests.firewall.TC_02_Proto.test_001_rule) ... ok
test_000_single_str (qubesadmin.tests.firewall.TC_03_DstPorts.test_000_single_str) ... ok
test_001_single_int (qubesadmin.tests.firewall.TC_03_DstPorts.test_001_single_int) ... ok
test_002_range (qubesadmin.tests.firewall.TC_03_DstPorts.test_002_range) ... ok
test_003_invalid (qubesadmin.tests.firewall.TC_03_DstPorts.test_003_invalid) ... ok
test_004_reversed_range (qubesadmin.tests.firewall.TC_03_DstPorts.test_004_reversed_range) ... ok
test_005_out_of_range (qubesadmin.tests.firewall.TC_03_DstPorts.test_005_out_of_range) ... ok
test_000_number (qubesadmin.tests.firewall.TC_04_IcmpType.test_000_number) ... ok
test_001_str (qubesadmin.tests.firewall.TC_04_IcmpType.test_001_str) ... ok
test_002_invalid (qubesadmin.tests.firewall.TC_04_IcmpType.test_002_invalid) ... ok
test_000_allowed_values (qubesadmin.tests.firewall.TC_05_SpecialTarget.test_000_allowed_values) ... ok
test_001_rule (qubesadmin.tests.firewall.TC_05_SpecialTarget.test_001_rule) ... ok
test_000_number (qubesadmin.tests.firewall.TC_06_Expire.test_000_number) ... ok
test_001_str (qubesadmin.tests.firewall.TC_06_Expire.test_001_str) ... ok
test_002_invalid (qubesadmin.tests.firewall.TC_06_Expire.test_002_invalid) ... ok
test_003_expired (qubesadmin.tests.firewall.TC_06_Expire.test_003_expired) ... ok
test_000_str (qubesadmin.tests.firewall.TC_07_Comment.test_000_str) ... ok
test_000_simple (qubesadmin.tests.firewall.TC_10_Rule.test_000_simple) ... ok
test_001_expire (qubesadmin.tests.firewall.TC_10_Rule.test_001_expire) ... ok
test_002_dstports (qubesadmin.tests.firewall.TC_10_Rule.test_002_dstports) ... ok
test_003_reject_invalid (qubesadmin.tests.firewall.TC_10_Rule.test_003_reject_invalid) ... ok
test_004_proto_change (qubesadmin.tests.firewall.TC_10_Rule.test_004_proto_change) ... ok
test_005_parse_str (qubesadmin.tests.firewall.TC_10_Rule.test_005_parse_str) ... ok
test_006_parse_str_comment (qubesadmin.tests.firewall.TC_10_Rule.test_006_parse_str_comment) ... ok
test_010_load_rules (qubesadmin.tests.firewall.TC_11_Firewall.test_010_load_rules) ... ok
test_020_set_rules (qubesadmin.tests.firewall.TC_11_Firewall.test_020_set_rules) ... ok
test_000_named_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_000_named_opts) ... ok
test_001_unnamed_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_001_unnamed_opts) ... ok
test_002_unnamed_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_002_unnamed_opts) ... ok
test_003_mixed_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_003_mixed_opts) ... ok
test_004_expire_absolute (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_004_expire_absolute) ... ok
test_005_expire_relative (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_005_expire_relative) ... ok
test_006_dsthost_aliases (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_006_dsthost_aliases) ... ok
test_007_none_errors (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_007_none_errors) ... ok
test_000_list (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_000_list) ... ok
test_001_list_default (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_001_list_default) ... ok
test_002_list_expire (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_002_list_expire) ... ok
test_002_list_raw (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_002_list_raw) ... ok
test_003_list_raw_reload (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_003_list_raw_reload) ... ok
test_010_add_after (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_010_add_after) ... ok
test_011_add_before (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_011_add_before) ... ok
test_012_add_zero_prefix_family (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_012_add_zero_prefix_family) ... FAIL
test_020_del_number (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_020_del_number) ... ok
test_021_del_rule (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_021_del_rule) ... ok
test_030_reset (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_030_reset) ... ok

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

Package "zstd-1.5.7-1.fc41.x86_64" is already installed.
Package "python3-rpm-4.20.1-1.fc41.x86_64" is already installed.

[1/5] Verify package files              100% | 750.0   B/s |   3.0   B |  00m00s
[2/5] Prepare transaction               100% |  78.0   B/s |   3.0   B |  00m00s
[3/5] Installing pylint-0:3.3.7-1.fc41. 100% |  24.5 MiB/s |  50.1 KiB |  00m00s
[4/5] Installing openssl-1:3.2.6-2.fc41 100% | 289.6 MiB/s |   1.7 MiB |  00m00s
[5/5] Installing python3-xlib-0:0.33-8. 100% |  39.0 MiB/s |   1.5 MiB |  00m00s
=== HEAD 75080fe1740ca4ec5cb7aa2b5dbde23926ac77d8 ===
$ PYTHONPATH=test-packages:. python3 -m unittest qubesadmin/tests/firewall.py qubesadmin/tests/tools/qvm_firewall.py -v
test_000_accept_allowed (qubesadmin.tests.firewall.TC_00_RuleChoice.test_000_accept_allowed) ... ok
test_001_value_list (qubesadmin.tests.firewall.TC_00_RuleChoice.test_001_value_list) ... ok
test_010_reject_others (qubesadmin.tests.firewall.TC_00_RuleChoice.test_010_reject_others) ... ok
test_000_allowed_values (qubesadmin.tests.firewall.TC_01_Action.test_000_allowed_values) ... ok
test_001_rule (qubesadmin.tests.firewall.TC_01_Action.test_001_rule) ... ok
test_000_hostname (qubesadmin.tests.firewall.TC_02_DstHost.test_000_hostname) ... ok
test_001_ipv4 (qubesadmin.tests.firewall.TC_02_DstHost.test_001_ipv4) ... ok
test_002_ipv4_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_002_ipv4_prefixlen) ... ok
test_003_ipv4_parse_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_003_ipv4_parse_prefixlen) ... ok
test_003a_ipv4_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_003a_ipv4_zero_prefixlen) ... ok
test_004_ipv4_invalid_prefix (qubesadmin.tests.firewall.TC_02_DstHost.test_004_ipv4_invalid_prefix) ... ok
test_005_ipv4_reject_shortened (qubesadmin.tests.firewall.TC_02_DstHost.test_005_ipv4_reject_shortened) ... ok
test_006_ipv4_invalid_addr (qubesadmin.tests.firewall.TC_02_DstHost.test_006_ipv4_invalid_addr) ... ok
test_007_ipv4_invalid_network (qubesadmin.tests.firewall.TC_02_DstHost.test_007_ipv4_invalid_network) ... expected failure
test_010_ipv6 (qubesadmin.tests.firewall.TC_02_DstHost.test_010_ipv6) ... ok
test_011_ipv6_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_011_ipv6_prefixlen) ... ok
test_012_ipv6_parse_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_012_ipv6_parse_prefixlen) ... ok
test_012a_ipv6_zero_prefixlen (qubesadmin.tests.firewall.TC_02_DstHost.test_012a_ipv6_zero_prefixlen) ... ok
test_013_ipv6_invalid_prefix (qubesadmin.tests.firewall.TC_02_DstHost.test_013_ipv6_invalid_prefix) ... ok
test_014_ipv6_invalid_addr (qubesadmin.tests.firewall.TC_02_DstHost.test_014_ipv6_invalid_addr) ... ok
test_015_ipv6_invalid_network (qubesadmin.tests.firewall.TC_02_DstHost.test_015_ipv6_invalid_network) ... expected failure
test_020_invalid_hostname (qubesadmin.tests.firewall.TC_02_DstHost.test_020_invalid_hostname) ... ok
test_000_allowed_values (qubesadmin.tests.firewall.TC_02_Proto.test_000_allowed_values) ... ok
test_001_rule (qubesadmin.tests.firewall.TC_02_Proto.test_001_rule) ... ok
test_000_single_str (qubesadmin.tests.firewall.TC_03_DstPorts.test_000_single_str) ... ok
test_001_single_int (qubesadmin.tests.firewall.TC_03_DstPorts.test_001_single_int) ... ok
test_002_range (qubesadmin.tests.firewall.TC_03_DstPorts.test_002_range) ... ok
test_003_invalid (qubesadmin.tests.firewall.TC_03_DstPorts.test_003_invalid) ... ok
test_004_reversed_range (qubesadmin.tests.firewall.TC_03_DstPorts.test_004_reversed_range) ... ok
test_005_out_of_range (qubesadmin.tests.firewall.TC_03_DstPorts.test_005_out_of_range) ... ok
test_000_number (qubesadmin.tests.firewall.TC_04_IcmpType.test_000_number) ... ok
test_001_str (qubesadmin.tests.firewall.TC_04_IcmpType.test_001_str) ... ok
test_002_invalid (qubesadmin.tests.firewall.TC_04_IcmpType.test_002_invalid) ... ok
test_000_allowed_values (qubesadmin.tests.firewall.TC_05_SpecialTarget.test_000_allowed_values) ... ok
test_001_rule (qubesadmin.tests.firewall.TC_05_SpecialTarget.test_001_rule) ... ok
test_000_number (qubesadmin.tests.firewall.TC_06_Expire.test_000_number) ... ok
test_001_str (qubesadmin.tests.firewall.TC_06_Expire.test_001_str) ... ok
test_002_invalid (qubesadmin.tests.firewall.TC_06_Expire.test_002_invalid) ... ok
test_003_expired (qubesadmin.tests.firewall.TC_06_Expire.test_003_expired) ... ok
test_000_str (qubesadmin.tests.firewall.TC_07_Comment.test_000_str) ... ok
test_000_simple (qubesadmin.tests.firewall.TC_10_Rule.test_000_simple) ... ok
test_001_expire (qubesadmin.tests.firewall.TC_10_Rule.test_001_expire) ... ok
test_002_dstports (qubesadmin.tests.firewall.TC_10_Rule.test_002_dstports) ... ok
test_003_reject_invalid (qubesadmin.tests.firewall.TC_10_Rule.test_003_reject_invalid) ... ok
test_004_proto_change (qubesadmin.tests.firewall.TC_10_Rule.test_004_proto_change) ... ok
test_005_parse_str (qubesadmin.tests.firewall.TC_10_Rule.test_005_parse_str) ... ok
test_006_parse_str_comment (qubesadmin.tests.firewall.TC_10_Rule.test_006_parse_str_comment) ... ok
test_010_load_rules (qubesadmin.tests.firewall.TC_11_Firewall.test_010_load_rules) ... ok
test_020_set_rules (qubesadmin.tests.firewall.TC_11_Firewall.test_020_set_rules) ... ok
test_030_core2_v1_zero_netmask (qubesadmin.tests.firewall.TC_11_Firewall.test_030_core2_v1_zero_netmask) ... ok
test_000_named_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_000_named_opts) ... ok
test_001_unnamed_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_001_unnamed_opts) ... ok
test_002_unnamed_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_002_unnamed_opts) ... ok
test_003_mixed_opts (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_003_mixed_opts) ... ok
test_004_expire_absolute (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_004_expire_absolute) ... ok
test_005_expire_relative (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_005_expire_relative) ... ok
test_006_dsthost_aliases (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_006_dsthost_aliases) ... ok
test_007_none_errors (qubesadmin.tests.tools.qvm_firewall.TC_00_RuleAction.test_007_none_errors) ... ok
test_000_list (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_000_list) ... ok
test_001_list_default (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_001_list_default) ... ok
test_002_list_expire (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_002_list_expire) ... ok
test_002_list_raw (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_002_list_raw) ... ok
test_003_list_raw_reload (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_003_list_raw_reload) ... ok
test_010_add_after (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_010_add_after) ... ok
test_011_add_before (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_011_add_before) ... ok
test_012_add_zero_prefix_family (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_012_add_zero_prefix_family) ... ok
test_020_del_number (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_020_del_number) ... ok
test_021_del_rule (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_021_del_rule) ... ok
test_030_reset (qubesadmin.tests.tools.qvm_firewall.TC_10_qvm_firewall.test_030_reset) ... ok

----------------------------------------------------------------------
Ran 69 tests in 0.013s

OK (expected failures=2)
$ HOME=/home/user USER=user ENABLE_SLOW_TESTS=1 PYTHONPATH=test-packages:. python3 -m unittest qubesadmin/tests/backup/backupcompatibility.py -v
test_000_qubes_xml_r2 (qubesadmin.tests.backup.backupcompatibility.TC_00_QubesXML.test_000_qubes_xml_r2) ... ok
test_010_qubes_xml_r4 (qubesadmin.tests.backup.backupcompatibility.TC_00_QubesXML.test_010_qubes_xml_r4) ... ok
test_210_r2 (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_210_r2) ... /usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=232) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
ok
test_220_r2_encrypted (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_220_r2_encrypted) ... *** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 609 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 621 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 632 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 646 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 658 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 667 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 676 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 684 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 691 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 699 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 707 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 714 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 721 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 729 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 736 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 744 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=603) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 751 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
ok
test_230_r2_uncompressed (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r2_uncompressed) ... /usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=941) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
ok
test_230_r4 (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4) ... skipped 'scrypt not installed'
test_230_r4_compressed (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_compressed) ... skipped 'scrypt not installed'
test_230_r4_custom_compression (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_custom_compression) ... skipped 'scrypt not installed'
test_230_r4_optional_compression (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_optional_compression) ... skipped 'scrypt not installed'
test_230_r4_uncommon_compression (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_uncommon_compression) ... skipped 'scrypt not installed'
test_230_r4_uncommon_compression_forced (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_230_r4_uncommon_compression_forced) ... skipped 'scrypt not installed'
test_300_r4_no_space (qubesadmin.tests.backup.backupcompatibility.TC_10_BackupCompatibility.test_300_r4_no_space) ... skipped 'scrypt not installed'
test_210_r2 (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_210_r2) ... /usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=1258) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
ok
test_220_r2_encrypted (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_220_r2_encrypted) ... *** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1635 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1646 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1656 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1669 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1681 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1690 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1699 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1710 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1717 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1725 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1733 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1740 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1747 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1755 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1762 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1770 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=1629) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/subprocess.py:1140: ResourceWarning: subprocess 1777 is still running
  _warn("subprocess %s is still running" % self.pid,
ResourceWarning: Enable tracemalloc to get the object allocation traceback
*** WARNING : deprecated key derivation used.
Using -iter or -pbkdf2 would be better.
ok
test_230_r2_uncompressed (qubesadmin.tests.backup.backupcompatibility.TC_11_BackupCompatibilityIntoLVM.test_230_r2_uncompressed) ... /usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=28) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
/usr/lib64/python3.13/multiprocessing/popen_fork.py:67: DeprecationWarning: This process (pid=1967) is multi-threaded, use of fork() may lead to deadlocks in the child.
  self.pid = os.fork()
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


Report
======
964 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |4      |NC         |NC         |75.00       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |29     |NC         |NC         |48.28       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |130    |NC         |NC         |46.92       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|function |1      |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    lxml 
      \-etree (qubesadmin.backup.core2)
    qubesadmin 
      \-backup 
      | \-core2 (qubesadmin.tests.firewall)
      \-firewall (qubesadmin.backup.core2,qubesadmin.tests.firewall,qubesadmin.tests.tools.qvm_firewall)
      \-tests (qubesadmin.tests.tools.qvm_firewall)
      \-tools 
      | \-qvm_firewall (qubesadmin.tests.tools.qvm_firewall)
      \-vm (qubesadmin.backup.core2)



1693 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |1161   |68.58 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |187    |11.05 |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |123    |7.27  |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |222    |13.11 |NC       |NC         |
+----------+-------+------+---------+-----------+



Duplication
-----------

+-------------------------+------+---------+-----------+
|                         |now   |previous |difference |
+=========================+======+=========+===========+
|nb duplicated lines      |0     |NC       |NC         |
+-------------------------+------+---------+-----------+
|percent duplicated lines |0.000 |NC       |NC         |
+-------------------------+------+---------+-----------+



Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10
```

</details>

Fixes QubesOS/qubes-issues#9323

Written with AI assistance.
