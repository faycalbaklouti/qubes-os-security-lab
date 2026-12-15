# EXP-U31-01: Unbounded 802.1Q Priority-VLAN (`VID=0`) Untagging (`CVE-2026-99805`) and Missing Receive Headroom Cap (`CVE-2026-143522`) Across `eth0 -> br0 -> ip_rcv_core` in R4.3 (`6.6.44`) and R4.4 `main` (`6.18.62`) Stubdomains

## Summary

In Qubes OS 4.3.2 (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, `release4.3` `45b6b8687b08`, `Linux 6.6.44`) **and** on the R4.4 development branch (`main` `33cfacfd50a1`, `Linux 6.18.62`), the stubdomain kernel compiles `drivers/net/xen-netfront.c`, `net/bridge/`, `net/core/dev.c`, and `net/ipv4/` without either:
- `052a62de6e46` (upstream `d3ff07f5acc5`, `v6.6.163`, **`CVE-2026-99805`**: `net: limit priority VLAN untag depth` to `VLAN_MAX_DEPTH = 8`), or
- `24c33bbd11c6` (upstream `b10c986f1769`, `v6.6.164`, **`CVE-2026-143522`**: `net: prevent receive header offset overflow during decapsulation`, `SKB_MAX_RX_HEADROOM = U16_MAX / 2 = 32767`).

When an HVM qube has a net qube, `rootfs/init` (lines 74–88) bridges `eth0` (`xen-netfront`, connected to the untrusted net qube's `xen-netback`) and `vif<domid>.0-emu` (QEMU's TAP device) onto `br0` with no netfilter or ebtables rules (`# CONFIG_NETFILTER is not set`), and starts BusyBox `1.36.1` `udhcpd` on `br0`. Even though `br0` has no IPv4 address assigned, `udhcpd` binds `0.0.0.0:67` with `SO_BINDTODEVICE("br0")` (`networking/udhcp/socket.c:udhcp_listen_socket`), causing `br_pass_frame_up()` (`net/bridge/br_input.c:33-73`, which enforces no MTU check on local bridge delivery) to deliver broadcast IPv4 packets (`255.255.255.255:67`) into `__netif_receive_skb_core()` -> `ip_rcv()` -> `ip_route_input_slow()` (`brd_input`) -> `ip_local_deliver()` -> `udp_rcv()`.

## Technical Mechanism

1. **Unbounded `check_vlan_id:` retry loop (`net/core/dev.c:5620-5645` in `v6.6.44`)**:
   - Even with `# CONFIG_VLAN_8021Q is not set` and `# CONFIG_BRIDGE_VLAN_FILTERING is not set`, `__netif_receive_skb_core()` handles `802.1Q` (`0x8100`) and `802.1AD` (`0x88a8`) priority tags (`VID = 0`) at `check_vlan_id:`: when `skb_vlan_tag_get_id(skb) == 0`, it calls `__vlan_hwaccel_clear_tag(skb)`, `skb = skb_vlan_untag(skb)` (pulling 4 bytes and advancing `skb->data`), and `goto another_round`, repeating with no depth limit.
2. **Multi-page frame assembly and 16-bit header-offset wrap**:
   - `xen-netfront` negotiates `feature-sg = 1`, `feature-gso-tcpv4 = 1`, and `feature-gso-tcpv6 = 1` with the net qube's backend (verified in XenStore `/local/domain/<dm>/device/vif/0`), accepting multi-slot frames up to `MAX_SKB_FRAGS = 17` pages (~68 KiB).
   - Each `skb_vlan_untag()` advances `skb->data` relative to `skb->head`. Because `struct sk_buff` stores `network_header` and `transport_header` as `u16` offsets from `skb->head`, >16,370 nested `VID=0` tags push `skb->data - skb->head` past `65,535`, wrapping `skb->network_header` modulo `65536`. Downstream L3/L4 protocol handlers then compute negative/huge pull lengths or read header fields outside the active packet bounds (`CVE-2026-99805` upstream commit `d3ff07f5acc5`, discovered in Google kvmCTF research).

## Threat-Model Placement and Exposure Window

- **Attacker**: Compromised net qube (`sys-net`, `sys-firewall`, or custom ProxyVM), or the paired HVM guest on `br0`.
- **Affected setups**:
  - **Permanent exposure**: Any networked HVM qube that keeps QEMU's emulated NIC (`rtl8139` / `e1000`), including Windows HVM qubes without Qubes Windows Tools PV network drivers and standalone non-PV OS HVMs.
  - **Boot-window exposure (~3 seconds)**: Standard Linux HVM qubes with PV drivers (`eth0` stays attached to the net qube and bridged on `br0` until the guest kernel loads `xen_platform_pci` and unplugs `nic0`, triggering QEMU's `DEVICE_DELETED` QMP event and `/etc/qemu-ifdown`, which brings `eth0` down and detaches it from `br0`).
  - **Not exposed**: PVH qubes (no stubdomain) and netless HVM qubes (such as default `sys-net` and `sys-usb`).
- **Claim-bar classification**: Although a stubdomain holds Xen foreign-memory and disk privileges over its paired HVM guest (making net-qube -> stubdomain kernel memory-safety bugs architecturally cross-boundary), this defensive audit followed `prompt.md` Method 2 ("Defensive audit only, no weaponized PoC ... A security claim needs a shown effect of the net qube on the stubdomain beyond a crash of that one qube's device model; otherwise the item is a reliability or hardening item") and verified reachability and the `VLAN_MAX_DEPTH = 8` fix non-destructively on the wire without building an out-of-bounds memory-corruption exploit. Framed honestly as **`[bug:low]` (kernel hardening / per-HVM stubdomain DoS & memory-safety backport gap, `tracker-only` under `qubes-devel` steer unless bundled into a Fable-authored stubdomain kernel update PR)**.

## Live Verification (Nested Lab `u31` and Bare-Metal `perf3bm`)

Using `poc/net_tester.py` from `e2e-exp-u31-net` against the live stubdomain interface `vif<dm_id>.0`, we transmitted broadcast `DHCPDISCOVER` frames wrapped in `0`, `2`, `8` (`VLAN_MAX_DEPTH`), `9` (`VLAN_MAX_DEPTH + 1`), and `12` consecutive `802.1Q` `VID=0` priority tags (`0x8100 0x0000`), followed by a post-test `depth=0` control frame:

| Environment | Stubdomain Package / Kernel | `depth=0,2,8` `DHCPOFFER` | `depth=9` `DHCPOFFER` | `depth=12` `DHCPOFFER` | `depth0_post` `DHCPOFFER` | Console `udhcpd` `OFFER` Delta | Evidence Log |
|---|---|---|---|---|---|---|---|
| Nested lab `u31` (`boot_id=7aba5961-e69f-4cd4-8182-d3122fcd2991`, `KSM on at L0`) | Stock `4.3.4-1.fc41` (`Linux 6.6.44`) | `True, True, True` | **`True` (unfixed)** | **`True` (unfixed)** | `True` | `+6` (`1 -> 7`) | `poc/netqube-4arm-u31.log` |
| Nested lab `u31` | Rebuilt `4.3.4-1.u31k66164.fc41` (`Linux 6.6.164`) | `True, True, True` | **`False` (dropped)** | **`False` (dropped)** | `True` | **`+4` (`1 -> 5`)** | `poc/netqube-4arm-u31.log` |
| Nested lab `u31` | Rebuilt `4.3.4-1.u31k61862.fc41` (`Linux 6.18.62`, matching `main`) | `True, True, True` | **`True` (unfixed on `main`!)** | **`True` (unfixed on `main`!)** | `True` | `+6` (`1 -> 7`) | `poc/k61862-probe-u31.log` |
| Nested lab `u31` | Reverted stock `4.3.4-1.fc41` (`Linux 6.6.44`) | `True, True, True` | **`True` (unfixed)** | **`True` (unfixed)** | `True` | `+6` (`1 -> 7`) | `poc/netqube-arm4-revert-u31.log` |
| Bare-metal `perf3bm` (`boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, `KSM=0`) | Stock `4.3.4-1.fc41` (`Linux 6.6.44`) | `True, True, True` | **`True` (unfixed)** | **`True` (unfixed)** | `True` | `+6` (`1 -> 7`) | `poc/perf3bm-confirmation.log` |
| Bare-metal `perf3bm` (`KSM=0`, under `/root/e2e/LOCK`) | Rebuilt `4.3.4-1.u31k66164.fc41` (`Linux 6.6.164`) | `True, True, True` | **`False` (dropped)** | **`False` (dropped)** | `True` | **`+4` (`1 -> 5`)** | `poc/perf3bm-confirmation.log` |

## Remediation

- On `release4.3`: bump `LINUX_VERSION` from `6.6.44` to `6.6.164` (with `CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"`, see `finding-03/report.md`).
- On `main`: bump `LINUX_VERSION` from `6.18.62` to `>= 6.18.64` (or backport `d3ff07f5acc5` and `b10c986f1769`).
