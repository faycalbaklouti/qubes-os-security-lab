# End-to-End Proof: `qvm-firewall` `dst6=::/0` and `dst4=0.0.0.0/0` preservation (`QubesOS/qubes-issues#9323`)

- **Target repository:** `QubesOS/qubes-core-admin-client` (base `main` `9bd168a0688eb48ff711a45994b393adcb1d9945`, commit `75080fe1740ca4ec5cb7aa2b5dbde23926ac77d8`; cherry-picked onto `release4.3` `57a4b6c` / `v4.3.36` as `52d4105` to build installable R4.3 dom0 RPMs)
- **Fixes:** `QubesOS/qubes-issues#9323`
- **Environment:** Live Qubes OS 4.3.2 nested lab under KVM (`KSM on at L0`), `dom0` `boot_id` `d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7`, Xen `4.19.6`, `dom0` kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables-1.1.6-2.fc44.x86_64`, `tcpdump-4.99.6-3.fc44.x86_64`.
- **Packages tested in `dom0`:**
  - Before (stock): `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `python3-qubesadmin-4.3.36-1.fc41.noarch` (`rpm -V` clean)
  - After (patched): `qubes-core-admin-client-4.3.36-1.if5.fc41.noarch`, `python3-qubesadmin-4.3.36-1.if5.fc41.noarch` (`rpm -V` clean; restored to stock `4.3.36-1.fc41` with `rpm -V` clean after test)

## Before vs. After Summary

Topology: dual-stack 3-qube Xen network chain (`client -> firewall-vm -> upstream-vm` with `ipv6=1` enabled, HTTP servers listening on `[2001:db8::10]:8080`, `198.51.100.10:8080`, and `198.51.100.11:8080`, `tcpdump` capturing on `firewall-vm`'s upstream `eth0` interface).

| Check | Stock `4.3.36-1.fc41` | Patched `4.3.36-1.if5.fc41` |
|---|---|---|
| `qvm-firewall <vm> add --before=0 accept proto=tcp dst6=::/0` (above `drop`) | Silently drops `dst6=::/0` (`action=accept proto=tcp`, `HOST` = `-`); loads `ip protocol tcp accept` in **both** IPv4 and IPv6 nftables chains | Preserves `action=accept proto=tcp dst6=::/0` (`HOST` = `::/0`); loads `ip6 nexthdr tcp ip6 daddr ::/0 accept` in IPv6 chain only |
| Outbound traffic under `dst6=::/0` (`tcpdump` on `firewall-vm` `eth0`) | IPv6 HTTP `200` (`10` pkts) **and** leaked IPv4 HTTP `200` (`10` IPv4 TCP pkts forwarded) | IPv6 HTTP `200` (`10` pkts); IPv4 rejected (`curl` exit `7`, **`0` IPv4 TCP pkts forwarded**) |
| Symmetric `dst4=0.0.0.0/0` rule (`tcpdump` on `firewall-vm` `eth0`) | Drops `dst4=0.0.0.0/0` (`action=accept proto=tcp`) | Preserves `action=accept proto=tcp dst4=0.0.0.0/0`; IPv4 HTTP `200` (`10` pkts), IPv6 rejected (**`0` IPv6 TCP pkts forwarded**) |
| Regression (`198.51.100.10/32 tcp 8080`, `del`, `reset`, R2/R3 v1 backup `netmask="0"`, `pylint`) | — | `198.51.100.10` HTTP `200`, `198.51.100.11` rejected (`rc=7`); `69/69` unit + `22/22` `backupcompatibility` tests pass; `pylint` `10.00/10` |

## Untested Scope

- Tested on a nested Qubes OS 4.3.2 lab (`KSM on at L0`) with Linux `qubes-firewall` (`NftablesWorker`) and Fedora 41/44 packages; not tested against `qubes-mirage-firewall` or GUI Qube Settings Firewall tab editing of `/0` rules.

## Files in This Folder

- `before.log` — verbatim `dom0`, `nft`, `curl`, and `tcpdump` output on stock `4.3.36-1.fc41`
- `after.log` — verbatim `dom0`, `nft`, `curl`, and `tcpdump` output on patched `4.3.36-1.if5.fc41` (`dst6=::/0` and `dst4=0.0.0.0/0`)
- `regression.log` — specific `/32` CIDR regression check, `del`/`reset`, and stock RPM restore (`rpm -V` clean)
- `unit-before.log`, `unit-after.log` — Fedora 41 container pre-fix failing (`3` failures) and post-fix passing (`69` firewall/CLI tests, `22` slow backup-compatibility tests, `pylint 10.00/10`) traces
- `9323-before.pcap`, `9323-after-dst6.pcap`, `9323-after-dst4.pcap` — raw `tcpdump` packet captures from `firewall-vm` `eth0` (stored via Git LFS)
