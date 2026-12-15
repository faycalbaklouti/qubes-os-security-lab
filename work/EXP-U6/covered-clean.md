# EXP-U6 — surfaces audited that held up (or are already filed)

Sources: live read-only dumps `live/{dom0,sys-firewall,sys-net,sys-usb}.txt` (12 Dec 15:39; sys-firewall boot `eab2a660`, sys-net boot `ad6cd021`, sys-usb boot `6aa37376`, dom0 boot `67a87fa9`), follow-up live read-only queries `live2/sys-net-q1.txt` (sys-net boot `52fc89ec`) and `finding-01/poc/live-sys-firewall-netns.log` (dom0 boot `7f0f933a`, sys-firewall boot `5b3b53e1`; the lab was rebooted between the two sessions). Source: `qubes-core-agent-linux` `573c5c05` (live package `qubes-core-agent-4.3.48-1.fc44`), `qubes-app-linux-usb-proxy` `4591e95` (live `qubes-usb-proxy-4.3.6-1.fc44`). Template packages: `nftables-1.1.6-2`, `tinyproxy-1.11.2-8`, `systemd-259.10-1`, `NetworkManager-1.56.1-2`, VM kernel `6.18.66-2.qubes`. KSM: not relevant (no timing/memory claims).

Items marked **FILED** are real but already covered by tracker advisories or open PRs and were not re-reported.

## 1. nftables rulesets (sys-firewall and sys-net, live `nft list ruleset`)

| Chain / object | Hook, priority, policy | Why it holds |
|---|---|---|
| `ip qubes prerouting` + `antispoof` (`qubes-antispoof.nft`) | prerouting, `raw` (-300), accept | `iifgroup 2 goto antispoof`; only `iifname . saddr` pairs from `allowed` pass, everything else counter-drop. Runs after defrag (-400) and before conntrack (-200), so spoofed packets never create conntrack entries. `ip saddr @downstream drop` stops upstream injecting downstream source IPs. vif-route-qubes adds the set element before `ip link set ... up` (lines 224-233). |
| `ip6 qubes prerouting` / `antispoof` | same | Empty `allowed` set when the qube has no IPv6 → all IPv6 from vifs dropped (live counter 11 pkts in sys-firewall, 14 in sys-net: the downstream qubes' link-local DAD/RS/MLD). Correct fail-closed. |
| `ip qubes input` | input, filter, **drop** | invalid → drop; `iifgroup 2 udp dport 68` dropped before `established` (no DHCP-client spoofing from downstream); downstream may only send ICMP and get `host-prohibited` for anything else; uplink traffic only established/related. tinyproxy `0.0.0.0:8082` and `[::]:8082` in sys-net are therefore unreachable from vifs and from the LAN (checked chains; qrexec reaches it via `127.0.0.1`). |
| `ip6 qubes input` / `_icmpv6` | input, filter, drop | From vifs: non-ICMPv6 rejected, RA and Redirect dropped. From uplink: ICMPv6 (needed for NDP) and link-local DHCPv6 client only. sys-net answers ICMPv6 echo from the LAN (design; NDP needs ICMPv6). |
| `ip/ip6 qubes forward` | forward, filter, accept | invalid drop, established accept, `oifgroup 2 drop` (no unsolicited traffic into downstream qubes, no qube-to-qube forwarding). **FILED:** policy accept for uplink→uplink forwarding = PR #705 / qubes-issues#11320. |
| `ip/ip6 qubes postrouting` | nat, srcnat | masquerade except towards vifs and lo. |
| `ip qubes dnat-dns` (`qubes-setup-dnat-to-ns`) | nat prerouting, dstnat | sys-firewall: `10.139.1.{1,2}` → themselves (resolv.conf holds the virtual IPs). sys-net: both → `10.0.2.3` (NM's resolver; `cycle()` over one server). Atomic `add/delete/re-add` chain replacement. No-DNS case installs drops (fail closed). **FILED:** stale DNAT'd conntrack flows after DNS change = advisory 49 / PR #711; IPv6 DNS = PR #592/#462 (upstream design work). |
| `ip qubes-firewall forward` (`firewall.py` `init`) | forward, filter 0, **drop** | established accept; non-vif accept; per-source `qbs-*` chains jump; unknown sources hit policy drop. Live chains for `10.137.0.9/.10` have the expected `accept` from `action=accept`. **FILED:** runtime tightening/ conntrack = advisory 07 / PR #704; IPv6 `nexthdr` = advisory 24 / PR #714; stop/restart leak = advisory 02-05 / qubes-issues#11352 / PR #680. |
| `ip qubes-firewall prerouting/postrouting` (`update_connected_ips`) | raw -300 | Drops packets claiming a connected qube IP arriving from (or leaving to) a non-vif interface. Live set covers all 6 `connected-ips` incl. halted qubes. |
| `inet qubes-nat-accel` flowtable | ingress / forward filter+5 | Only offloads `iifgroup 2 → oifgroup 1` TCP/UDP after both filter tables accepted the first packets. In sys-net the physical uplink is group 0, so offload never engages there (performance only). Stale `vif6.0` in the device list is harmless (6.16+ name-based netdev hooks). Interface names with `-` are skipped by the `case` filter (performance only). **FILED:** offload bypass of later-added kill-switch rules = audit `vpn-netvm-leaks.md` F7; conntrack drop of `[OFFLOAD]` flows = PR #704. |
| `qubes-ipv6-disabled.nft` | — | **FILED:** never loaded because `qubes-iptables` compares `ip6tables` instead of `ipv6` = qubes-issues#11375 / PR #710 (live sys-firewall indeed has full `ip6 qubes` and no `qbs-filter`). |

## 2. sysctls (live sys-firewall; sys-net equivalent)

| Key | Live value | Assessment |
|---|---|---|
| `net.ipv4.ip_forward` | 1 (netvm/proxyvm) | set by `network-proxy-setup.sh`; reset to 0 by `network-proxy-stop.sh`. |
| `net.ipv6.conf.all.forwarding` | 0 | only enabled when `/qubes-netvm-gateway6` exists — correct. |
| `rp_filter` | all=0, default/eth0/vif=2 | loose; effective max(all,if)=2. Anti-spoofing is enforced by nft `antispoof` instead, which is stricter (per-interface IP pairs). Fine. |
| `route_localnet` | 0 everywhere | DNAT to 127.x would fail, but `qubes-setup-dnat-to-ns` only uses resolved's upstream / resolv.conf, and NM uses `rc-manager=file` (live sys-net resolv.conf = `10.0.2.3`). Fine. |
| `accept_redirects` (v4/v6) | 0 (lo 1, irrelevant) | with forwarding on, redirects are ignored anyway. `secure_redirects=1` is moot. |
| `send_redirects` | 0 (lo 1) | fine. |
| `accept_source_route` | 0 | fine. |
| `proxy_arp` | 1 on `vif*` only | set by vif-route-qubes line 114; needed for routed /32 design; downstream qubes have permanent neighbour entries for the gateway (`setup-ip`), and there is no L2 between vifs. |
| `arp_*`, `drop_gratuitous_arp` | defaults | point-to-point vifs with permanent neighbours (live `ip neigh` = PERMANENT). Fine. |
| `accept_ra` / `autoconf` | 1 on eth0/vif | vif: RA dropped by `_icmpv6` and by antispoof (link-local source). eth0: RA only from the upstream net qube; IPv6 forwarding is off when IPv6 isn't configured, so no downstream effect. |
| `mc_forwarding` | 0 | no multicast routing; multicast/broadcast from vifs hits `input` → rejected (non-ICMP). `icmp_echo_ignore_broadcasts=1`. |
| `ipfrag_*`, `nf_conntrack_frag6_*` | defaults | defrag runs at -400 before `antispoof`; reassembled packets are filtered. |
| `tcp_timestamps` | 0 | from `config-overrides/20_tcp_timestamps.conf`. |
| `net.netfilter.nf_conntrack_max` | 3584 in sys-firewall | Observation only, not filed: sized from the 500 MB boot memory and shared by all downstream qubes, so one qube holding ~3.6k assured connections can block new connections for its siblings until it is shut down (`conntrack_purge` on vif offline). This is kernel default sizing and a DoS-only design question (no per-qube `ct count` limit); left for a maintainer-view/priority judge rather than reported. Not reproduced. |
| `harden-network-interfaces` (`81-qubes.conf.optional`) | opt-in | **finding-01**: the two `net.ipv6.max_*` lines never apply. The per-interface lines do apply (verified, `finding-01/poc/*.log`). |
| `drop_unsolicited_na` (`80-qubes.conf`) | applied at boot via glob incl. `default`, and to uplinks by `setup-ip` prefixes | fine. |

## 3. Uplink / interface setup scripts

- `network/setup-ip`: validates qubesdb reads with explicit status-2 handling; `ip -- ...` everywhere; permanent neighbour for gateway; resolv.conf written only if not protected; NM keyfile written `0600`. MAC-derived UUID uses only `[0-9a-f]` from sysfs. Fine.
- `network/vif-route-qubes`: strict `^vif(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$` name check and domid bound; MAC validated by regex before use; conntrack purge before re-adding an IP (`conntrack_purge` parses exact tool output); set elements added before link up. Fine.
- `network/vif-qubes-nat.sh` (opt-in "hide real IPs"): netdev ingress antispoof with policy drop in the per-vif netns; ARP limited to the qube's MAC/IP. Fine.
- `network/qubes-iptables`: **FILED** (#11375 / PR #710).
- `vm-systemd/network-proxy-{setup,stop}.sh`, `network-uplink-wait.sh`, `qubes-network-uplink@.service`, `udev-qubes-network.rules` (`99-qubes-network.rules`, only `DRIVERS=="vif"` eth*), `80-qubes-vif.link`. Fine. The live `qubes-network-uplink@eth0.service` failure in lab sys-net is a lab artifact (lab sys-net's `eth0` is a Xen vif with no `/qubes-ip`), not a product bug.

## 4. updates proxy (sys-net)

- `tinyproxy-updates.conf` / `updates-blacklist` (live = 4.3.48; upstream `main` already switches `StatFile` to a neutral page, 781b7093). Benign checks with the shipped config on `tinyproxy-1.11.2-8.fc44` (`test/tinyproxy/tinyproxy-checks.log`):

| Request | Result |
|---|---|
| `GET http://127.0.0.1:8082/`, `http://[127.0.0.1]:8082/` | 403 Filtered |
| `GET http://10.137.255.254/` | 403 Filtered (Whonix torified-check marker, qubes-issues#1482) |
| `GET http://localhost:8082/`, `http://[::1]:8082/` | 400 — no request loop even with `DisableViaHeader Yes` (inner origin-form request is rejected) |
| origin-form `GET / HTTP/1.0`, `CONNECT 127.0.0.1:443` | 403 Filtered |
| garbage line | 400; proxy keeps serving afterwards |
| `CONNECT` to non-443/873 port | refused (`ConnectPort`) |
| plain-HTTP `GET` to other loopback/LAN hosts and ports | allowed — by design: the filter is only the Whonix marker (comment in the file), not an access control; only TemplateVMs may call `qubes.UpdatesProxy` (dom0 `90-default.policy:78-79`). |

  `Allow 10.137.0.0/16` is irrelevant in practice (nft `input` rejects vif → 8082). PR #565 (open) proposes dropping the Whonix filter outside Whonix.
- `qubes.UpdatesProxy` = `/dev/tcp/127.0.0.1/8082` symlink; `qubes-updates-proxy.service` (`ConditionPathExists=|.../qubes-updates-proxy`, `Restart=on-failure`); forwarder socket only in qubes without the proxy service. Fine.
- `update-proxy-configs`: marker handling with `.qubes-orig` backup; `mktemp`; no untrusted input. Fine.

## 5. NetworkManager / systemd drop-ins (live sys-net, `live2/sys-net-q1.txt`)

- `NetworkManager.service.d/30_qubes.conf`: gated on `network-manager` service, ordered after bind-dirs/sysinit/uplink; `network-manager-prepare-conf-dir` moves connections to `/rw` and sets `unmanaged-devices=mac:fe:ff:ff:ff:ff:ff` (so NM never manages `vif*`; live `NetworkManager --print-config` confirms). Fine.
- `nm-30-qubes.conf` (`rc-manager=file`) keeps a real resolv.conf for `qubes-setup-dnat-to-ns` and `firewall.py dns_addresses()`. Fine.
- `nm-31-randomize-mac.conf`: scan MAC randomisation, `stable` cloned MAC per connection+boot, IPv6 privacy addresses (live sys-net has `temporary` address). Fine.
- `ModemManager.service.d`, `tinyproxy.service.d/30_not_needed_in_qubes_by_default.conf`, `resolved.conf.d/30_resolved-no-mdns-or-llmnr.conf` (mDNS/LLMNR off). Fine. No Qubes drop-ins exist for `wpa_supplicant`, `dnsmasq`, `systemd-resolved` (unit) or `qubes-network` (checked, none shipped).
- Dispatcher `qubes-nmhook` (up/vpn-up/vpn-down/dhcp4-change → DNAT refresh + proxy restart) and `30-qubes-external-ip`. Fine. **FILED:** IPv6 RDNSS handling = advisory 41.
- Known, not filed: NM sets sys-net's transient hostname from DHCP / reverse lookup (live: `policy: set-hostname ... (from address lookup)`); long-standing qubes-issues#938 and forum guides.

## 6. firewall.py reload handling

- SIGHUP/SIGTERM are blocked except around `read_watch()`, flags re-checked after unblocking; `RELOADING=1` + `MONOTONIC_USEC` then `READY=1` (systemd `notify-reload`). `handle_addr` falls back to a drop rule on parse/apply errors (fail closed) and bumps `qubes-firewall-handled`. Fine. `dns-addr` set refreshed on every apply, and `qubes-setup-dnat-to-ns` triggers `try-reload-or-restart` when DNS changes. Minor robustness note, not filed: `dns_addresses()` splits on a single space, so a hand-written resolv.conf with a tab or double space would make every rule apply fail closed (NM and setup-ip always write single spaces; PR #698 already edits this function).

## 7. sys-usb udev rules and usb-proxy scripts (installed rule files listed live in `live2/sys-net-q1.txt`; that qube has the same `qubes-usb-proxy-4.3.6-1.fc44` / `qubes-core-agent-4.3.48` packages as the lab sys-usb per `live/sys-usb.txt`; script source `4591e95`)

| File | Result |
|---|---|
| `80-qubes-usb-reset.rules` | sets `QUBES_USB_RESET=1` only for 20a0:42dd (Nitrokey 3 bootloader). Fine. |
| `99-qubes-usb.rules`, `99-qubes-block.rules`, `90-qubes-input-proxy.rules`, `90-qubes-virtual-input-device.rules`, `99-qubes-misc.rules`, `50-qubes-mem-hotplug.rules` | skip QEMU-emulated and opted-out devices, skip xen-blkfront/dm/zram; input proxy skips i8042/platform/ACPI and the virtual device; Xen device nodes `0660 root:qubes`. Fine. Input policy `qubes.InputKeyboard` deny / Mouse ask (live dom0). |
| `usb-export` | busid validated against `/sys/bus/usb/devices/<arg>`, `:` (interfaces) refused, qrexec argument charset forbids `/`; status re-checked before handing the socket to the kernel. **FILED:** line-continuation defect in `cleanup()` (audit `usb-u2f.md` F7, advisory 02-13); "racy" poll loop is a known FIXME. |
| `usb-import` | speed whitelist; devid bounded `0 <= devid < 2^32` (non-numeric fails closed). **FILED:** `$?`-after-`if !` and `[[` under `/bin/sh` (F6, advisory 02-13). |
| `qubes.USB`, `qubes.USBAttach`, `qubes.USBDetach`, `usb-reset`, `usb-detach-all` | inputs from dom0 (trusted) or sysfs; detach waits for usbip release before unbind (#62/#55 fixes present). **FILED:** USBDetach exit status (F6). dom0 extension items: usb-proxy#65, #66, qubes-issues#11339 (excluded by scope). |

Lab notes: the lab `sys-usb` has `provides_network=True` (so it runs tinyproxy and `qubes-firewall`); that is lab configuration, not the installer default, and was not treated as a finding.
