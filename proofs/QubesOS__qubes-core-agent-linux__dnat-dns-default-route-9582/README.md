# End-to-End Proof: Active default-route VPN DNS selection in `qubes-setup-dnat-to-ns` and `qubes-nmhook` (`QubesOS/qubes-issues#9582`)

- **Target repository:** `QubesOS/qubes-core-agent-linux` (base `main` `573c5c057134b6966c2d507e671d7f55dfbd5e1b`, commit `33e5bd82`; clean cherry-pick `8baf16bd` onto `release4.3` `e1cf5585` / `v4.3.48` to build installable R4.3 Fedora 44 VM RPMs)
- **Fixes:** `QubesOS/qubes-issues#9582`
- **Environment:** Live Qubes OS 4.3.2 nested lab under KVM (`KSM on at L0`), `dom0` `boot_id` `d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7`, Xen `4.19.6`, `dom0` kernel `6.18.64-1.qubes.fc41.x86_64`, Fedora 44 ProxyVM (`NetworkManager-1.56.1-2.fc44.x86_64`, `systemd-resolved-259.10-1.fc44.x86_64`, `nftables-1.1.6-2.fc44.x86_64`, `tcpdump-4.99.6-3.fc44.x86_64`).
- **Packages tested in VPN ProxyVM:**
  - Before (stock): `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `qubes-core-agent-network-manager-4.3.48-1.fc44.noarch` (`rpm -V` clean)
  - After (patched): `qubes-core-agent-networking-4.3.48-1.if5.fc44.noarch`, `qubes-core-agent-network-manager-4.3.48-1.if5.fc44.noarch` (`rpm -V` clean; restored to stock `4.3.48-1.fc44` with `rpm -V` clean after test)

## Before vs. After Summary

Topology: 3-qube Xen network chain (`client-vm -> vpn-proxy-vm -> upstream-vm`), with a real encrypted kernel WireGuard tunnel (`wg0`, `10.64.0.2/24 <-> 10.64.0.1:51820`, `AllowedIPs = 0.0.0.0/0`) managed by NetworkManager in `vpn-proxy-vm`, VPN-only DNS responders on `10.64.0.1:53` (`A 10.64.0.99`) and `10.64.0.3:53` (`A 10.64.0.98`), cleartext upstream DNS on `198.51.100.53:53` (`A 198.51.100.99`), and `tcpdump` capturing port-53 traffic on `wg0` and `eth0`.

| Scenario (queries sent from downstream `client-vm` to `10.139.1.1` & `10.139.1.2`) | Stock `4.3.48-1.fc44` | Patched `4.3.48-1.if5.fc44` |
|---|---|---|
| 1. Full-tunnel 1-DNS VPN (`10.64.0.1`) in default `ResolvConfMode=foreign` | `dnat-dns` maps `10.139.1.2 -> 10.139.1.1`; `@10.139.1.2` **times out** (`wg0` `tcpdump`: `10.64.0.2 > 10.139.1.1.53`) | `dnat-dns` maps **both** `10.139.1.1` & `10.139.1.2 -> 10.64.0.1`; **both resolve `A 10.64.0.99`** over `wg0` (`0` pkts to `10.139.1.1`) |
| 2. Full-tunnel 2-DNS VPN (`10.64.0.1, 10.64.0.3`) with unupdated foreign `/etc/resolv.conf` (`#9582` race) | `dnat-dns` keeps `10.139.1.1` & `10.139.1.2`; **both queries time out** (`wg0` `tcpdump`: `10.64.0.2 > 10.139.1.1.53` / `10.139.1.2.53`) | `dnat-dns` maps `10.139.1.1 -> 10.64.0.1` & `10.139.1.2 -> 10.64.0.3`; **both resolve (`10.64.0.99`, `10.64.0.98`)** over `wg0` |
| 3. Disconnect WireGuard VPN (`nmcli connection down wg0`) -> cleartext fallback | `qubes-nmhook` ignores `down`/`dns-change`; `dnat-dns` stays stuck on `10.64.0.1`; `@10.139.1.1` **times out** (`eth0` `tcpdump`: `> 10.64.0.1.53`) | `qubes-nmhook` updates `dnat-dns` back to `10.139.1.1`/`10.139.1.2`; **both resolve `A 198.51.100.99`** on `eth0` (`0` pkts to `10.64.0.1`) |
| Unit tests & linters | `3` new `TestSetupDnatResolved` tests fail on `main` | `39/39` `qubesagent` unit tests pass (`5` skipped), `shellcheck` clean, `pylint --errors-only` clean |

## Untested Scope

- Tested on Qubes OS 4.3.2 (`fedora-44-xfce` ProxyVM with `NetworkManager` + `systemd-resolved`, nested KVM lab with `KSM on at L0`); not live-tested on a Debian `qubes-core-agent-networking` `.deb` build (where `systemd-resolved` is not enabled by default and `get_dns_resolv_conf()` remains the active path) or with IPv6 DNS DNAT.

## Files in This Folder

- `before.log` — verbatim `resolvectl`, `nft`, client DNS query, and `tcpdump` output across all 3 scenarios on stock `4.3.48-1.fc44`
- `after.log` — verbatim `resolvectl`, `nft`, client DNS query, and `tcpdump` output across all 3 scenarios on patched `4.3.48-1.if5.fc44`
- `restore.log` — stock `4.3.48-1.fc44` RPM restore and `rpm -V` verification
- `unit-before.log`, `unit-after.log` — pre-fix failing (`3` failures) and post-fix passing (`39` `qubesagent` tests, `shellcheck`, `pylint`) traces
- `9582-before-s1-wg0.pcap`, `9582-before-s2-wg0.pcap`, `9582-before-s3-eth0.pcap`, `9582-after-s1-wg0.pcap`, `9582-after-s2-wg0.pcap`, `9582-after-s3-eth0.pcap` — raw `tcpdump` packet captures on `wg0` and `eth0` (stored via Git LFS)
