# EXP-U6 — Qubes OS 4.3.2 networking, firewall, updates-proxy and USB-proxy configuration review

Result: **1 new low-priority bug** (opt-in hardening partly a no-op). Everything else checked is either correctly configured or already covered by tracker advisories 04/05/07/24/41/49 and open PRs (#704, #705, #710, #711, #714, #680, #565, usb-proxy#65/#66).

## Findings

| # | Severity (proposed) | Component | Boundary crossed | Default / opt-in | Evidence tier | PoC result |
|---|---|---|---|---|---|---|
| 01 | LOW, `[bug:low]`, no security impact demonstrated | `qubes-core-agent-linux` `network/81-qubes.conf.optional` + `network/vif-route-qubes` | none claimed (net qube accepts IPv6 HBH/DestOpts packets addressed to itself that the user asked to drop) | opt-in (`harden-network-interfaces`) | Live Qubes 4.3.2 lab sys-firewall in a throwaway netns (shipped systemd 259.10 + shipped file) + Fedora 44 container with the real script block + veth/netns functional check | pre-fix both sysctls stay `2147483647` and DestOpts/HBH datagrams are delivered; post-fix both `0`, only plain UDP delivered |

Details: `finding-01/report.md`; patch `finding-01/patch/qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch` (3 lines, `git apply --check` clean on `573c5c05`); logs `finding-01/poc/`.

Root cause in one line: cae4590a moved the two "Must be set system-wide" `net.ipv6.max_*` lines into a file that vif-route-qubes applies with `--prefix` filters that exclude them, and `max_hbh_opts_length` is not a real kernel key (it is `max_hbh_length`).

## Observations deliberately not filed

- `nf_conntrack_max` = 3584 in sys-firewall (sized from 500 MB boot memory, shared by all downstream qubes). One qube holding a few thousand assured connections could block new connections for its siblings. DoS-only, kernel default sizing, fix would be a design choice (per-qube `ct count` limit or larger table). Not reproduced; left for the priority judge.
- `firewall.py dns_addresses()` splits resolv.conf on a single space; a hand-edited file with tabs fails closed for all qubes. Not reachable from untrusted input; PR #698 already edits this function.
- sys-net hostname taken from DHCP / reverse lookup by NetworkManager: known (qubes-issues#938, forum guides).
- `qubes-nat-accel` never offloads in sys-net (physical uplink is group 0, rule needs `oifgroup 1`): performance only, not measured.

## Clean / already-covered surfaces (full table in `covered-clean.md`)

- nftables: all chains in `ip/ip6 qubes`, `ip/ip6 qubes-firewall`, `inet qubes-nat-accel` on live sys-firewall and sys-net (hooks, priorities, policies, antispoof ordering vs defrag/conntrack, `dnat-dns`, ICMP/ICMPv6, RA/redirect drops, DHCP port 68, multicast/broadcast, link-local, fragments).
- sysctls: forwarding, rp_filter, route_localnet, redirects, source route, proxy_arp, accept_ra/autoconf, mc_forwarding, frag, tcp_timestamps, drop_unsolicited_na.
- Scripts: setup-ip, vif-route-qubes, vif-qubes-nat.sh, qubes-setup-dnat-to-ns, network-proxy-setup/stop, qubes-nmhook, 30-qubes-external-ip, network-manager-prepare-conf-dir, update-proxy-configs; firewall.py reload/signal handling.
- Updates proxy: tinyproxy-updates.conf / updates-blacklist exercised with benign curl and raw requests on tinyproxy 1.11.2-8 (filter, ConnectPort, loops, malformed requests); reachable only via qrexec from TemplateVMs.
- NM / systemd drop-ins for NetworkManager, ModemManager, tinyproxy, resolved; none shipped for wpa_supplicant/dnsmasq/qubes-network.
- sys-usb udev rules and usb-proxy scripts: no new defects beyond audit F6/F7 (advisory 02-13), usb-proxy#65/#66, qubes-issues#11339.

## Environment and versions

Live lab Qubes OS 4.3.2: dom0 `qubes-core-dom0-4.3.53`, Xen `4.19.6-7`; template `qubes-core-agent-4.3.48-1.fc44`, `nftables-1.1.6-2`, `tinyproxy-1.11.2-8`, `systemd-259.10-1`, `NetworkManager-1.56.1-2`, VM kernel `6.18.66-2.qubes`. Boot IDs recorded in `covered-clean.md` header and each log. Container tests: Fedora 44 image with the same systemd/tinyproxy/nftables builds on the AWS build host (boot `4dbd51d9`, host kernel 7.0). KSM not relevant to any result here. Package freshness against `security-testing` was not re-checked in this lane.

Nothing was posted publicly or on Matrix. finding-01 still needs the adversarial verifier, priority judge and maintainer-view review before any submission.
