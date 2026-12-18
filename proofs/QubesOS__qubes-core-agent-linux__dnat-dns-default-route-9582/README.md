# QubesOS/qubes-issues#9582: DNS behind a NetworkManager VPN qube (live test of a patch that was not sent)

Client qubes can lose DNS behind a VPN qube that NetworkManager manages ([QubesOS/qubes-issues#9582](https://github.com/QubesOS/qubes-issues/issues/9582)). In three WireGuard scenarios on a live Qubes OS 4.3.2 system, DNS queries from a client qube timed out with the stock packages and resolved with a patched build. After the VPN was disconnected (scenario 3), the stock capture on `eth0` also shows one query still addressed to the former VPN resolver `10.64.0.1`, where it timed out. The VPN was off by then, so cleartext DNS on `eth0` is the intended fallback. With the patch, both queries resolved that way, through the upstream DNS server.

Raw logs: [`before.log`](before.log) for the stock packages and [`after.log`](after.log) for the patched ones. Each holds the `resolvectl`, `nft`, client DNS query and `tcpdump` output of all 3 scenarios.

The patch was not sent upstream. A review put it on hold for rework on 13 December 2026. It was still on hold on 18 December 2026. The review found that it also changes which DNS servers a qube uses when its resolver comes from `/etc/resolv.conf` and not from NetworkManager. That is the Tailscale case that upstream commit `59736122` ("Only consider global DNS servers if they exist") fixed. The finding comes from a scripted check of the changed function with stubbed inputs. No live run covered such a setup, so the results below hold only for the three NetworkManager WireGuard scenarios.

## Result

The three scenarios:

1. Full-tunnel VPN with one DNS server (`10.64.0.1`).
2. Full-tunnel VPN with two DNS servers (`10.64.0.1, 10.64.0.3`) and a stale foreign resolv.conf, the `#9582` race.
3. WireGuard VPN turned off, cleartext fallback.

| # | Stock | Patched |
|---|---|---|
| 1 | `@10.139.1.2` **times out** | **both resolve**, over `wg0` |
| 2 | **both queries time out** | **both resolve**, over `wg0` |
| 3 | `@10.139.1.1` **times out** | **both resolve**, on `eth0` |

The downstream client sent its queries to `10.139.1.1` and `10.139.1.2`. With the patch the answers were `A 10.64.0.99` in scenario 1, `10.64.0.99` and `10.64.0.98` in scenario 2, and `A 198.51.100.99` in scenario 3. In scenario 2, `/etc/resolv.conf` had not been updated yet. Scenario 3 turns the VPN off with `nmcli connection down wg0`. Stock is `4.3.48-1.fc44` and patched is `4.3.48-1.if5.fc44`. Scenario 1 runs in the default `ResolvConfMode=foreign`.

Unit tests and linters: on `main`, 3 of the 4 new `TestSetupDnatResolved` tests fail and the fourth, a regression check, passes. With the patch the runner reports `Ran 39 tests` and `OK (skipped=5)`, so 34 `qubesagent` tests pass and 5 are skipped. `shellcheck` and `pylint --errors-only` are clean.

`dnat-dns` and `tcpdump` results by scenario:

| # | Stock | Patched |
|---|---|---|
| 1 | `dnat-dns` maps `10.139.1.2 -> 10.139.1.1`; `wg0` `tcpdump`: `10.64.0.2 > 10.139.1.1.53` | `dnat-dns` maps **both** `10.139.1.1` and `10.139.1.2 -> 10.64.0.1`; `0` pkts to `10.139.1.1` |
| 2 | `dnat-dns` keeps `10.139.1.1` and `10.139.1.2`; `wg0` `tcpdump`: `10.64.0.2 > 10.139.1.1.53` / `10.139.1.2.53` | `dnat-dns` maps `10.139.1.1 -> 10.64.0.1` and `10.139.1.2 -> 10.64.0.3` |
| 3 | `qubes-nmhook` ignores `down` / `dns-change`; `dnat-dns` stays stuck on `10.64.0.1`; `eth0` `tcpdump`: `> 10.64.0.1.53` | `qubes-nmhook` updates `dnat-dns` back to `10.139.1.1` / `10.139.1.2`; `0` pkts to `10.64.0.1` |

## How it was tested

Three qubes form a Xen network chain, `client-vm -> vpn-proxy-vm -> upstream-vm`.

- NetworkManager in the VPN qube manages a real, encrypted kernel WireGuard tunnel: `wg0`, `10.64.0.2/24 <-> 10.64.0.1:51820`, `AllowedIPs = 0.0.0.0/0`.
- VPN-only DNS responders listen on `10.64.0.1:53` and `10.64.0.3:53`. They answer `A 10.64.0.99` and `A 10.64.0.98`.
- A cleartext upstream DNS server listens on `198.51.100.53:53` (`A 198.51.100.99`).
- `tcpdump` captures port-53 traffic on `wg0` and `eth0`.

The patch changes `qubes-setup-dnat-to-ns` and `qubes-nmhook` in `QubesOS/qubes-core-agent-linux`. It is commit `33e5bd82` on `main` `573c5c057134b6966c2d507e671d7f55dfbd5e1b`. It was cherry-picked cleanly as `8baf16bd` onto `release4.3` `e1cf5585` (`v4.3.48`) to build installable R4.3 RPMs for Fedora 44.

Packages in the VPN qube:

- Before (stock): `qubes-core-agent-networking-4.3.48-1.fc44.noarch` and `qubes-core-agent-network-manager-4.3.48-1.fc44.noarch`, with `rpm -V` clean.
- After (patched): `qubes-core-agent-networking-4.3.48-1.if5.fc44.noarch` and `qubes-core-agent-network-manager-4.3.48-1.if5.fc44.noarch`, with `rpm -V` clean. After the test the qube was restored to stock `4.3.48-1.fc44`, again with `rpm -V` clean.

## Environment

- Live Qubes OS 4.3.2 nested under KVM. KSM was on at the outer host. The test measures pass or fail, not a timing or memory figure.
- dom0: boot_id `d9e207f4-f2f6-447d-bfee-1e5b4d2c7df7`, Xen `4.19.6`, kernel `6.18.64-1.qubes.fc41.x86_64`.
- VPN qube: Fedora 44 (`fedora-44-xfce`) with these packages:
  - `NetworkManager-1.56.1-2.fc44.x86_64`
  - `systemd-resolved-259.10-1.fc44.x86_64`
  - `nftables-1.1.6-2.fc44.x86_64`
  - `tcpdump-4.99.6-3.fc44.x86_64`

## Not covered

- A setup that takes its resolver from `/etc/resolv.conf`, such as Tailscale or a name server the user set.
- A plain net qube without a VPN, such as `sys-net` or `sys-firewall`. The review lists it as a missing regression check.
- A Debian `qubes-core-agent-networking` `.deb` build. There `systemd-resolved` is not enabled by default and `get_dns_resolv_conf()` remains the active path.
- IPv6 DNS DNAT.

## Files in this folder

- [`before.log`](before.log), [`after.log`](after.log): the two runs.
- [`restore.log`](restore.log): the restore of the stock `4.3.48-1.fc44` RPMs and the `rpm -V` check.
- [`unit-before.log`](unit-before.log): the unit tests before the fix, with `3` failures.
- [`unit-after.log`](unit-after.log): after the fix, with 34 `qubesagent` tests passing and 5 skipped, `shellcheck` and `pylint`.
- Six raw `tcpdump` packet captures on `wg0` and `eth0`, stored with Git LFS:
  - stock: [`9582-before-s1-wg0.pcap`](9582-before-s1-wg0.pcap), [`9582-before-s2-wg0.pcap`](9582-before-s2-wg0.pcap), [`9582-before-s3-eth0.pcap`](9582-before-s3-eth0.pcap)
  - patched: [`9582-after-s1-wg0.pcap`](9582-after-s1-wg0.pcap), [`9582-after-s2-wg0.pcap`](9582-after-s2-wg0.pcap), [`9582-after-s3-eth0.pcap`](9582-after-s3-eth0.pcap)

Models used: verification by Gemini 4 Carbon, patch by Gemini 4 Carbon, patch review by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
