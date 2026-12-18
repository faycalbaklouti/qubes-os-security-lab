# qvm-firewall drops a /0 destination, so an IPv6-only rule also lets IPv4 through (QubesOS/qubes-issues#9323)

A firewall rule meant to accept TCP to any IPv6 address also accepted TCP to any IPv4 address on Qubes OS 4.3.2. The client drops `::/0` because its prefix length is 0, leaving the stored rule without an address family. With the patch the destination stays, and the firewall qube forwarded only the family that the rule names. The runs were on 13 December 2026.

The report is [QubesOS/qubes-issues#9323](https://github.com/QubesOS/qubes-issues/issues/9323), filed by a user in June 2024. No pull request was opened: on 14 December 2026 the audit stopped sending non-security changes upstream, so the fix stays in this record.

Raw logs: [the stock run](before.log), [the patched run](after.log) and [the regression run](regression.log). The [Files](#files) section lists the packet captures and unit-test logs.

## Result

Three test qubes form a chain with IPv6 enabled (`ipv6=1`): a client qube, a firewall qube and an upstream qube. HTTP servers listen on port 8080 of 2001:db8::10, 198.51.100.10 and 198.51.100.11. `tcpdump` captures on `eth0` of the firewall qube, its uplink. The client qube has a `drop` rule, and dom0 adds the rule under test above it with `qvm-firewall <vm> add --before=0 accept proto=tcp dst6=::/0`.

| Check | Stock | Patched |
|---|---|---|
| Rule stored | no destination | `dst6=::/0` |
| IPv6 request | HTTP 200 | HTTP 200 |
| IPv4 request | HTTP 200 | refused, curl exit 7 |
| IPv4 TCP packets on the uplink | 10 | 0 |
| IPv6 TCP packets on the uplink | 10 | 10 |

The stored rules, as `qvm-firewall --raw list` prints them. Stock 4.3.36 ([before.log](before.log), lines 22 and 23):

```text
action=accept proto=tcp
action=drop
```

With the patch ([after.log](after.log), lines 21 and 22):

```text
action=accept proto=tcp dst6=::/0
action=drop
```

<details><summary>Stock: both nftables chains accept all TCP, and 10 IPv4 packets reach the uplink</summary>

From [before.log](before.log), lines 25 to 36 and 64 to 65:

```text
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
BEFORE_IPV4_TCP_PKTS_ON_ETH0=10
BEFORE_IPV6_TCP_PKTS_ON_ETH0=10
```

</details>

<details><summary>Patched: only the IPv6 chain accepts TCP, and no IPv4 packet reaches the uplink</summary>

From [after.log](after.log), lines 24 to 35 and 53 to 54:

```text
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
AFTER_DST6_IPV4_TCP_PKTS_ON_ETH0=0
AFTER_DST6_IPV6_TCP_PKTS_ON_ETH0=10
```

</details>

### The IPv4-only rule

With the patched packages, `dst4=0.0.0.0/0` stays in the rule. The IPv4 request got HTTP 200 with 10 packets on the uplink, and the IPv6 request was refused with none. Stock was not run live with this rule. On `main` the unit test for it fails ([unit-before.log](unit-before.log)).

<details><summary>Patched, IPv4-only rule: the destination stays, and only the IPv4 chain accepts TCP</summary>

From [after.log](after.log), lines 62 to 75 and 91 to 92:

```text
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
AFTER_DST4_IPV4_TCP_PKTS_ON_ETH0=10
AFTER_DST4_IPV6_TCP_PKTS_ON_ETH0=0
```

</details>

## Regression checks

All with the patched packages, from [regression.log](regression.log) and [unit-after.log](unit-after.log):

- A rule for one host, `198.51.100.10/32` on TCP port 8080: that host answered with HTTP 200, and `198.51.100.11` was refused (curl exit 7).
- After `del` and `reset` the list is back to the single accept rule.
- Unit tests in a Fedora 41 container: on `main` 3 of 68 tests fail. With the patch the run of 69 tests is OK. Both runs list the same 2 expected failures.
- The `backupcompatibility` tests cover R2 and R3 v1 backups with `netmask="0"`. The 22-test run passed with 14 R4 backup tests skipped because the container lacks `scrypt`.
- `pylint` rates the touched files 10.00/10.

## The patch and how it was tested

The patch is commit `75080fe1740ca4ec5cb7aa2b5dbde23926ac77d8` for QubesOS/qubes-core-admin-client, on `main` at `9bd168a0688eb48ff711a45994b393adcb1d9945`. The patch file is not in this folder.

For RPMs that install on an R4.3 dom0, the commit was cherry-picked onto `release4.3` at `57a4b6c` (tag `v4.3.36`) as `52d4105`. Stock is `4.3.36-1.fc41`, and patched is `4.3.36-1.if5.fc41`. `rpm -V` was clean with each set, and again after the return to stock at the end ([regression.log](regression.log), line 22).

Qubes OS 4.3.2 ran as a KVM guest, with KSM on in the outer host. The checks compare stored rules and count packets, so timing and memory sharing play no part. The firewall qube runs the Linux `qubes-firewall` service with its `NftablesWorker`.

<details><summary>Versions and boot ID, from the header of the stock run</summary>

```text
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
```

</details>

## Not covered

- `qubes-mirage-firewall` as the firewall qube.
- Editing `/0` rules in the Firewall tab of Qube Settings.

## Files

The logs show the test qubes under longer lab names.

| File | What it holds |
|---|---|
| [before.log](before.log) | stock run: rule list, `nft` rules, `curl` and `tcpdump` output |
| [after.log](after.log) | patched run, for `dst6=::/0` and `dst4=0.0.0.0/0` |
| [regression.log](regression.log) | the `/32` rule, `del` and `reset`, and the return to the stock RPMs |
| [unit-before.log](unit-before.log), [unit-after.log](unit-after.log) | unit tests on `main` and with the patch, and `pylint` |
| [9323-before.pcap](9323-before.pcap), [9323-after-dst6.pcap](9323-after-dst6.pcap), [9323-after-dst4.pcap](9323-after-dst4.pcap) | packet captures from `eth0` of the firewall qube, stored with Git LFS |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
