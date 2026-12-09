# Lane e5 (Round 2) — Popular Qubes Forum DNS / VPN / proxy guides, Round-2 hardened fail-closed drop-ins, and 100%-transparent live Trace 45

Date: 2026-12-09. Workspace: `/srv/qubes-lab/runs/expansion-20261209/lane-e5-round2/` (Round-1 `lane-e5-forum-guides/`, `repos/`, and `tracker/` untouched).

## Read this first: evidence tiers, package state, and full lab disclosures

- **Three distinct evidence tiers are presented here and kept strictly separate:**
  1. **Live Qubes OS 4.3.2 reproduction (`Trace 45` Round-2, 24 phases `A0`–`D9`, `tcpdump -nn -i eth0` on `sys-net`):** `45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.{txt,cast}` (`117,278` bytes `.txt`, `157,018` bytes `.cast`, `1,606` asciinema v2 events over `1437.50s`, byte-for-byte identical stream) executed `run_live_trace_forum_dns_vpn.sh` against the live Qubes OS 4.3.2 nested-KVM lab using throwaway `t45-client -> t45-sys-dns / t45-sys-vpn -> sys-net` qubes (`sys-firewall` and templates untouched; temporary `ethtool -K` offload changes on `sys-net` `eth0` echoed verbatim and restored + verified at cleanup). Every `dom0` and VM command that changes or measures something is echoed inside the trace (**no `vm_quiet` helper and no `conntrack -F` by the harness**). Two things are not shown as the literal command: one read-only check at the start (`qvm-ls --raw-list | grep -q '^t45-'`, line 205 of the script) is not echoed, and file pushes appear as a `# push` line with the file's SHA-256, followed by the hash computed inside the qube. After every restart or uplink re-attach of the guide qube the script also detaches and re-attaches the client's `netvm` (shown in the trace each time; Qubes's `vif-route-qubes` then forgets the client's connections in the guide qube), and the standard probes open new sockets in every phase. `C0` is the only phase that carries a connection across an event.
  2. **Linux network-namespace models (`qubes-core-agent-linux` tag `v4.3.48`, NOT live Qubes):**
     - Round-1 guide model (`106` phases across **11 forum topics / 17 guide variants**, `#13749` alone having 7 variants; `lane-e5-forum-guides/results/RESULTS.md`);
     - The Round-1 reviewer's 4-namespace overlay harness (`verify-fable-e5/tests/`, copied to `tests/fable-harness/`, with two scenarios added by this lane, `s16` and `s23`; it is the reviewer's model, not a second model of this lane; `270` phases in `logs/netns-all-phases.tsv`, running unmodified `v4.3.48` `qubes-antispoof.nft`, `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-ipv6-disabled.nft`, `qubes-iptables`, `qubes-setup-dnat-to-ns`, `qubes-nat-accel` flowtable, and `firewall.py` across all three IPv6 states `v6off-real`, `v6off-disabledfile`, and `v6on`, with **persistent open client UDP & TCP sockets**) plus multi-namespace fragmented-IPv6 / synthetic-`ip6 dnat-dns` / wildcard-`wg*` adversarial tests (`logs/carbon-adversarial.log`).
  3. **Source-only reading** of archived forum JSON (`lane-e5-forum-guides/forum-json/*.json`) for guides or sections not executed end to end.
- **Exact live package NVRs & truthful package-freshness disclosure (`Trace 45` preflight & Section 0):**
  - **`dom0` (`Qubes release 4.3.2 (R4.3)`):** `xen-hypervisor-4.19.6-6.fc41`, `kernel-6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `qubes-gui-daemon-4.3.18-1.fc41`, `qubes-manager-4.3.25-1.fc41`. **Truthful freshness note:** the unrelated QSB-126/127/128 `xen-4.19.6-7` and `qubes-gui-*-4.3.20` packages are not installed on this lab, and no repository update query (`qubes-dom0-update --check-only` / `dnf check-update`) was recorded for `dom0` or the templates — **do not label `Trace 45` "latest + security-testing"; package freshness is unverified beyond the exact installed NVRs listed here**.
  - **`fedora-44-xfce` (`Fedora release 44`):** `qubes-core-agent-4.3.48-1.fc44`, `qubes-core-agent-networking-4.3.48-1.fc44`, `nftables-1.1.6-2.fc44`, `conntrack-tools-1.4.8-12.fc44.x86_64`, **`iptables-nft-1.8.11-13.fc44` (preinstalled by default:** `/usr/sbin/iptables -> /etc/alternatives/iptables -> /usr/bin/iptables-nft`), `systemd-resolved-259.10-1.fc44`, `tcpdump-4.99.6-3.fc44`. `qubes-core-agent-networking` requires `nftables` and `conntrack-tools`, **not** `iptables`. The network files of upstream tag `v4.3.48` (`e1cf558`) are byte-identical to upstream `qubes-core-agent-linux` `main` (`573c5c0` on 2026-12-09); the installed `4.3.48` RPM/DEB package version matches (installed VM files were not diffed byte-for-byte against the git tag).
  - **`debian-13-xfce` (`Debian 13.8`, trixie):** `qubes-core-agent 4.3.48-1+deb13u1`, `qubes-core-agent-networking 4.3.48-1+deb13u1`, `nftables 1.1.3-1`, `conntrack 1:1.4.8-2` installed, **`iptables` NOT installed by default** (`dpkg -l`: `un iptables <none>`, no `/usr/sbin/iptables` binary), `systemd-resolved` not installed (`un <none>`).
- **Complete disclosure of lab stand-ins and test scope:**
  - `dnscrypt-proxy`, third-party VPN apps (Mullvad, ProtonVPN, IVPN, Amnezia), `sing-box`, `clash`, and NetworkManager OpenVPN daemons were not run. Stand-ins replaced them: `e5dnssrv.py` answering `192.0.2.127` on `127.0.0.1:53` (a real `dnscrypt-proxy` may also send its own startup bootstrap lookups from `sys-dns` itself on port 53); and in Section D a dummy `tun0` interface (`0.0.0.0/1` + `128.0.0.0/1`) plus `/usr/lib/qubes/qubes-setup-dnat-to-ns` on `vpn-down` (live) or an IP-in-IP tunnel (netns model).
  - In the live lab, the "upstream (ISP) resolver" is the QEMU virtual-network resolver `10.0.2.3`, and the `#3354` firewall rule used gateway IP `10.0.2.2` (whereas the guide enters a provider hostname).
  - Live `A4`–`A5` ran `#13749` post #17's `sys-dns` `rc.local` directly without a second `t45-sys-wall` qube (the netns model ran `sys-dns + sys-wall` together with identical results, because `sys-wall`'s `rc.local` only invokes `iptables -t nat -F/-A PR-QBS`, which fails unconditionally on R4.3). `fedora-44-minimal` is not installed in the lab, so `A3` and `A5` tested missing `iptables` by moving `/usr/sbin/iptables` aside on `fedora-44-xfce`.
  - `#13749` post #119's two `systemctl ... systemd-resolved` lines were commented `[lab-removed]` in the pushed script (printed visibly in-band in `Trace 45`).
  - Under nested KVM + Xen PV networking, `ethtool -K <iface> tx off tso off gso off gro off` was run **visibly in-band** on throwaway `t45-*` interfaces and `sys-net` `eth0`/throwaway backend `vif` (`sys-firewall`'s `vif` was never touched), and `sys-net` `eth0` was set back to the four values recorded before the run (`tx-checksumming: on`; TSO, GSO and GRO were already `off`) and listed again at cleanup. "Stock defaults" in the trace is the script's own label: that these are the boot defaults of `sys-net` was not checked.
- **Adversarial review integration:** Both Round-1 adversarial reviews — `anthropic/claude-fable-5-2` (`verify-fable-e5/review.md`, findings `F1`–`F8`) and `google/gemini-4-carbon` (`verify-carbon-e5/review.md`) — have been integrated in full into the Round-2 reference drop-ins, live `Trace 45`, and text below.

---

## 1. Plain-English results, most important first

| # | Guide (views on 2026-12-09) | Evidence tier | What happens on Qubes 4.3 | Rating |
|---|---|---|---|---|
| 1 | [#13749](https://forum.qubes-os.org/t/13749) sys-dns qube, **first post** (wiki, 12,972; R4.1 `fedora-36-minimal`) \| **Live Trace 45 (`A1`–`A3`)** + model \| **Every DNS query that the qubes behind `sys-dns` send to the Qubes DNS addresses skips the encrypting resolver and goes to the normal upstream (ISP) resolver in cleartext.** Live on `sys-net` `eth0`: **all `3/3` probes to `10.139.1.1`/`10.139.1.2` (`8` outbound port-53 packets)** left in `A1` (`fedora-44-xfce` with `iptables-nft` present and local resolver running on `127.0.0.1:53`), `A2` (resolver stopped), and `A3` (`iptables` absent). The 4th probe, sent straight to `8.8.8.8` (`1` more packet), left too, which the first post never redirected on any Qubes release. `PR-QBS` no longer exists on R4.3 (`iptables: No chain/target/match by that name.` x5), while `ip qubes dnat-dns` continues forwarding DNS upstream. Lookups keep working, so a reader who stops at the first post believes DNS is encrypted when it is not. The thread itself has said since December 2023 that these `iptables` rules do not work on Qubes 4.2 (posts #44–#51, #52, #65, #75) and offers `nftables` versions, but the first post (a wiki post, last changed on 2023-09-07) still shows the old commands with no warning. | **MEDIUM** (downgraded from first-pass HIGH): the guide's DNS encryption silently does nothing on 4.2/4.3. The reader ends up at stock Qubes cleartext DNS (not worse, no VPN tunnel bypassed), but believes otherwise. Community guide, not a Qubes bug. |
| 2 | #13749 **post #119** (nftables rewrite) | **Live Trace 45 (`B1`–`B2`)** + model \| Protects default Qubes DNS (`10.139.1.1`/`10.139.1.2`) at first (`B1`: all `3/3` default-DNS probes answered `192.0.2.127` locally, `0` default-path packets on `sys-net` `eth0`; `1` explicit `8.8.8.8` query leaves). After `sys-dns`'s network uplink is re-attached (`B2`: `qvm-prefs t45-sys-dns netvm ''` then `sys-net`; a `sys-net` restart re-attaches the uplink the same way in the netns model, not run separately live), Qubes rewrites `ip qubes dnat-dns` and `/etc/resolv.conf`, and **all `3/3` default-DNS probes (`8` outbound port-53 packets) leave `sys-net` `eth0` in cleartext again** (the explicit `8.8.8.8` probe, `1` packet, left before and after). \| **MEDIUM** for anyone using it (passes a day-one test, then silently reverts to cleartext after a `netvm` reconnect or `sys-net` restart until `sys-dns` reboots); small reach (`reads: 34` reply deep in the thread asking others to confirm). |
| 3 | [#3354](https://forum.qubes-os.org/t/3354) OpenVPN in a NetworkManager AppVM (7,152) | **Live Trace 45 (`D1`–`D9`)** + model \| Tells readers *"you can prevent dns-leak"* by selecting *"Limit outgoing internet connections to…"* on the VPN qube's GUI firewall tab and entering the provider's host name. That GUI choice always adds `specialtarget=dns` and `proto=icmp` exceptions, and the same tab states *"All DNS requests and ICMP (pings) will be allowed"*. Live in `D2` with dummy `tun0` down: **`3` cleartext DNS queries (`10.139.1.1` UDP, `10.139.1.1` TCP, `10.139.1.2` UDP = `8` outbound port-53 packets) and `1` ICMP echo request (`1.1.1.1`) leave `sys-net` `eth0`** (`4` marked probes / `9` outbound packets), while explicit `8.8.8.8` and TCP/80 are blocked. Both the strict `dom0` rule (`D3`, server IP only) and Round-2 `50-vpn-fail-closed` (`D4`–`D9`, including boot-time load and invalid `VPN_IF` >15 chars) leaked **`0` packets**. Forum post #19 asked whether `accept dns` means a DNS leak and got no answer. \| **MEDIUM.** Same GUI firewall mechanism as #19141 (Traces 06/07); here the guide promises the opposite of what the option does. Only DNS names and pings leave, and only while the tunnel is down. Live rule used IP `10.0.2.2` rather than a host name. |
| 4 | #13749 **post #17** (`qubist`, R4.1 `fedora-37-minimal`, `iptables`, `sys-dns` + `sys-wall`) \| **Live Trace 45 (`A4`–`A5`)** + model \| On **default `fedora-44-xfce`** (`iptables-nft-1.8.11-13.fc44` installed by default), `PR-QBS` fails while `iptables-nft` `FORWARD DROP` drops all forwarded port-53 traffic -> **`0` packets on `sys-net` `eth0`** (`A4`, **fails closed**, all client DNS lookups time out). When no `iptables` binary is present (`A5`, shown live on `fedora-44-xfce` by moving `/usr/sbin/iptables` away), **all `4/4` DNS probes (`9` outbound port-53 packets) bypass the resolver in cleartext**. Post #17 prescribes `fedora-37-minimal` (`dnf install qubes-core-agent-networking dnscrypt-proxy vim-minimal`, where `qubes-core-agent-networking` 4.3.48 no longer pulls in `iptables`); `fedora-44-minimal` is not installed in the lab (forum posts #10, #27, #66, #92 report minimal Fedora templates lacked `iptables`), while default `debian-13-xfce` was verified live to lack `iptables`. \| **LOW** on default `fedora-44-xfce` (fails closed, DNS broken) / **MEDIUM** in a qube without an `iptables` binary (silent cleartext DNS leak; shown live by moving `/usr/sbin/iptables` away on `fedora-44-xfce`). |
| 5 | [#21172](https://forum.qubes-os.org/t/21172) Mullvad WireGuard (9,020; titled `4.2&4.1`, `fedora-38` or later) \| Model + live template `iptables` check \| On **default `fedora-44-xfce`** (`iptables-nft` preinstalled), the guide's `iptables -I FORWARD -o eth0 -j DROP` works, so tunnel-down **fails closed** (`0` leaked packets; `PR-QBS` fails, leaving default Qubes DNS `10.139.1.1`/`10.139.1.2` broken even with the tunnel up). Default `debian-13-xfce` has no `iptables` binary (checked live; post #7 in the thread quotes a remark from another forum thread that `iptables` does not seem to be included in the Debian 12 template). In the model of `qubes-firewall-user-script` alone without `iptables`, tunnel-down leaked `11`–`12` packets, but the guide specifies Fedora and its WireGuard `wg-quick` profile also invokes `iptables` (post #5), which was not run. \| **LOW** on `fedora-44-xfce` (guide's stated distro; default DNS broken). **Not rated** on Debian / templates without `iptables` (not demonstrated end to end; no security impact demonstrated). |
| 6 | [#4244](https://forum.qubes-os.org/t/4244) "PSA: VPN for Dummies" (18,167; R4.0/R4.1) → `QubesOS-contrib/qubes-tunnel` (`3085492`) \| Model + live template `iptables` check + source reading \| Both `qubes-tunnel`'s RPM and DEB package metadata depend on `iptables`. On R4.3 with `iptables-nft`, `tunnel-restrict-firewall` sets `ip filter FORWARD` policy `drop` with no `tun+` accept rule (`QBS-FORWARD` no longer exists), so **the VPN qube forwards nothing even with the tunnel up** (fails closed, unusable on 4.3; model of `tunnel-restrict-firewall` only). Source reading: in post #5 the PSA's author recommends NetworkManager + GUI firewall rules instead (*"you can do this entirely in the GUI"*), which has the #3354 DNS and ping exceptions; post #28 asks about DNS leaks and gets no answer. | **Not a leak.** Usability break on 4.3. |
| 7 | [#23694](https://forum.qubes-os.org/t/23694) ProtonVPN app (21,003) & [#23804](https://forum.qubes-os.org/t/23804) IVPN app (4,443) | Model + source reading | Both guides use the same IPv4 + IPv6 `nft add rule [ip6] qubes custom-forward oifname eth0 counter drop` kill switch, which **fails closed** (`0` leaks) when the tunnel is down. Their optional `9.9.9.9` DNS DNAT rule *without* the kill switch sends cleartext DNS to `9.9.9.9` when the tunnel is down (`9` packets in model). (#23804's `rc.local` patch of `/opt/ivpn/etc/firewall.sh` is for DNS handover and was not run.) | **LOW** (keep LOW for #23694; **downgrade #23804 from first-pass MEDIUM to LOW**). |
| 8 | [#25107](https://forum.qubes-os.org/t/25107) Mullvad app (24,071; 4.3 and 4.2) | Model | With the guide's `nft` kill-switch section: **fails closed** (`0` leaks) in both tunnel-down events tested (disconnect and tunnel lost without a DNS change; uplink re-attach was not run for this guide). Without that optional section: leaks when disconnected (expected without an in-qube kill switch; Mullvad's own app firewall was not modelled). | **LOW / informational.** |
| 9 | [#26528](https://forum.qubes-os.org/t/26528) Mullvad, privsec.dev version (7,341) | Model (partial) | Main protection is Mullvad app Lockdown mode (untestable without a Mullvad account/daemon). The guide's optional `custom-forward` `nft` layer: **fails closed** (`0` leaks). | **Not rated** (core app protection untestable here). |
| 10 | [#39005](https://forum.qubes-os.org/t/39005) Amnezia VPN & AmneziaWG (5,740; R4.3 `debian-13-xfce` / `fedora-43-xfce`) \| Model + source reading \| Post #1 contains **two** Qubes setups: (a) the **AmneziaVPN GUI app** setup (`sys-vpn`/`sys-amnezia` on `debian-13-xfce`) puts IPv4 and IPv6 `nft add rule [ip6] qubes custom-forward oifname eth0 counter drop` rules in `qubes-firewall-user-script` (`qubes-firewall` is enabled by default on `provides_network=True` qubes) and **fails closed** (`0` leaks) across tunnel down and uplink re-attach; (b) from source reading only, post #1's separate **AmneziaWG CLI (`sys-awg`)** walkthrough (`awg-quick up awg0` in `/rw/config/rc.local`, `1.1.1.1`/`1.0.0.1` in downstream `/etc/resolv.conf`) omits any kill switch or `dom0` rule unless the reader copies Section 1's kill switch into `sys-awg` (not packet-tested end to end). \| **LOW** for Section 1 (downgraded from first-pass MEDIUM: no leak found, no security impact demonstrated; single layer only, no `dom0` rule). `sys-awg` section: source-only note, unrated (no security impact demonstrated). |
| 11 | [#19902](https://forum.qubes-os.org/t/19902) transparent proxy (4,896; R4.1 & R4.2) | Model (2 independent harnesses) | **First-pass claim retracted:** the guide includes a separate *"For Qubes R4.2"* `nftables` section plus `dom0` rules (`drop dns`, `drop icmp`, `drop`). Re-verified across `16` additional IPv4/IPv6 phases (with `dom0` rules and with in-qube rules alone): **0 leaked packets** across service stop and uplink re-attach. | **No leak found** (retract first-pass claim). |
| 12 | [#20438](https://forum.qubes-os.org/t/20438) VLESS (27,673) | Model | `dom0` rule allows only the server IP with both DNS and ICMP exceptions explicitly deleted (`qvm-firewall vless del --rule-no 1` x2). Tunnel down and after uplink re-attach: **fails closed** (`0` packets). | **No leak found.** |
| 13 | #13749 **posts #57, #92, #94, #165, and #21** (`nftables` & QubesDB variants) \| Model \| **Posts #57, #92, #94:** protected in steady state; **fail closed** (`0` leaks) when the resolver stops and across uplink re-attach. Caveat (thread post #153): all three run from `/rw/config/rc.local` *after* `qubes-network` enables forwarding (#94 also waits up to ~7 s for `dnscrypt-proxy`), so persistent sockets already sending during boot continued leaking in the boot-window model for #92 (and #119) while stopping for #57 (scenario `s62` of the Round-1 reviewer, `verify-fable-e5/evidence/13-guide-13749-variants-model.txt`; not run again in Round 2). **Post #165:** WIP firewall-qube `qubes-firewall.d` snippet (`custom-dnat-dns` at `dstnat - 1`), tested with a lab-supplied `sys-dns` listener/input half; survives firewall-qube re-attach. **Post #21** (first-post author's QubesDB variant): Qubes's `input` chain rejects client default-DNS lookups (`0` default leaks, DNS broken; explicit `8.8.8.8` leaves) until a `netvm` change resets QubesDB DNS keys and all default-DNS queries leak in cleartext (scenario `s61` of the Round-1 reviewer, same evidence file; the model uses its own probe set; not run again in Round 2). \| **No steady-state leak** in #57/#92/#94/#165 (early-boot `rc.local` window in #57/#92/#94; #165 is firewall-qube WIP half only; #21 breaks DNS then leaks after `netvm` change). |

Reviewed from source only, with no packet test:
- **#19072** MAC address randomisation (16,562; accurate for 4.3, informational), **#19004** Tailscale (5,169; mesh VPN, no anonymity claim), **#20933** `nftables` tutorial (7,456; informational, avoid same-priority `dstnat` races), **#31973** OpenBSD `sys-net` (`pf`, 10,861; not a Linux tunnel qube), **#19014** Whonix pointer (13,037), **#10874** Wi-Fi OPSEC (7,778), **#2522** tinyproxy over `qubes.ConnectTCP` with `networking none` (6,238), **#8039** VPN timezone (4,542).

---

## 2. Round-2 Hardened Fail-Closed Reference Drop-Ins (`reference/`)

Both reference scripts (`reference/50-sys-dns-fail-closed`, `sha256=70fcec3369502327…`; `reference/50-vpn-fail-closed`, `sha256=7eefb106bdc08014…`) pass `sh -n`, `dash -n`, `bash -n`, `shellcheck -s sh`, and `nft -c -f` across all three Qubes R4.3 IPv6 states (`qubes-ipv6.nft` with IPv6 off as stock 4.3.48 loads, `qubes-ipv6-disabled.nft`, and `qubes-ipv6.nft` with IPv6 enabled), and leaked **`0` packets across all `127/127` Round-2 `expect=noleak` `unshare -n` model phases** (`logs/netns-all-phases.tsv`), all multi-namespace adversarial phases (`logs/carbon-adversarial.log`), and all live `Trace 45` Section C (`C0`–`C6`) and Section D (`D4`–`D9`) phases:

1. **`F1` solved (evicting pre-existing flowtable-offloaded cleartext flows on runtime load/reload):**
   - Qubes R4.3 (`vif-route-qubes`) offloads established forwarded TCP and UDP flows into `flowtable qubes-accel` (`table inet qubes-nat-accel`), bypassing `forward` hooks. In Round 1, loading either drop-in into an already-forwarding qube without rebooting left pre-existing sockets leaking in the network-namespace model (`114`–`333` packets in `s14`, `675`–`1,116` packets in `s21`; the Round-1 files were not run live in that state).
   - Round-2 `50-sys-dns-fail-closed` and `50-vpn-fail-closed` automatically evict pre-existing forwarded conntrack/flowtable entries -> **`0` leaked packets** in `s14` and `s21` (IPv6 off and IPv6 on) and **`0` leaked packets** live in `Trace 45` `C0` (the `sys-dns` file and one open UDP socket whose conntrack entry was marked `[OFFLOAD]` before the load; the VPN file's eviction has no live phase).
   - The eviction is not instant when many connections are open. `50-vpn-fail-closed` runs one `conntrack -D` per source/destination pair. In the Round-2 reviewer's model it ran `1.0 s` for one client with 200 connections to 200 hosts, `5.0 s` for 1,000 and `14.9 s` for 3,000, and connections not yet deleted kept sending on the uplink during that time (`240`, `5,441` and `49,943` packets at two packets per second each); `0` packets after the file had returned. A qube restart has no such window.
2. **Side Effect `(a)` solved (`50-vpn-fail-closed` preserves the VPN ProxyVM's own local `OUTPUT` tunnel connection):**
   - A blanket `conntrack -F` wipes the VPN ProxyVM's own `OUTPUT` conntrack entry to its upstream VPN server, causing `ip qubes input` / `ip6 qubes input` (`policy drop`, allowing only `ct state related,established`) to drop server-to-ProxyVM UDP and TCP tunnel packets (`s23` `fable`: `4/4` IPv4/IPv6 UDP+TCP server pushes failed with `TimeoutError`).
   - Round-2 `50-vpn-fail-closed` collects the ProxyVM's local interface IPs (`ip -o addr show`, plus `127.0.0.0/8` and `::1`) and deletes **only forwarded flows where neither `orig-src` nor `reply-src` is a local IP of the ProxyVM** (`conntrack -D -s "$osrc" -r "$rsrc"`). In the 4-namespace `unshare -n` model `s23` (`proposed`, IPv6 off & on): **`0` leaked client packets** while **`4/4` (`IPv4 UDP`, `IPv4 TCP`, `IPv6 UDP`, `IPv6 TCP`) server-initiated pushes to the ProxyVM arrived intact** (versus `0/4` `TimeoutError` with `conntrack -F`). (Note: the live check before `D6` in `Trace 45` could not work as a test. Its packet (`51820 -> 10.0.2.3:53`) was routed into the dummy `tun0`, which still held `0.0.0.0/1`, so it timed out; and the kernel removes such a conntrack entry when `tun0` is deleted, whichever file is loaded (reproduced in the model with no reference file at all). The empty output after "(must still exist)" in the trace therefore says nothing about the file. Side Effect `(a)` is shown in the `unshare -n` model only.)
3. **Side Effect `(b)` solved (`50-sys-dns-fail-closed` preserves open TCP/53 connections already answered by `sys-dns`'s local resolver):**
   - A blanket `conntrack -D -p tcp --dport 53` broke an existing direct client TCP/53 connection to `sys-dns`'s local IP during runtime migration (`s16` `fable` Part 2: `AFTER_MIGRATE direct_prx=ERR:ConnectionResetError`).
   - Round-2 `50-sys-dns-fail-closed` deletes only port-53 conntrack entries where **neither `orig-src` nor `reply-src` is a local IP of `sys-dns`** (`conntrack -D -p "$proto" -s "$osrc" -r "$rsrc" --dport 53`). Flows already answered locally (DNATed to `reply-src=127.0.0.1` or connected directly to `reply-src=PRX_IP`) stay unbroken in the 4-namespace `unshare -n` model `s16` (`proposed` Parts 1 & 2, IPv6 off & on: `dnat_qdns=192.0.2.127`, `dnat_8888=192.0.2.127`, `direct_prx=192.0.2.127` across manual re-run, `qubes-firewall` restart, and runtime migration with `0` leaked packets, versus `ConnectionResetError` with blanket `conntrack -D --dport 53`). (Note: the live check after `C2` in `Trace 45` could not work as a test. The lab's stand-in resolver `e5dnssrv.py` closes every TCP connection after one answer, so a second query on the same connection is never answered, with or without a `qubes-firewall` restart (reproduced with the trace's own client code, with no firewall and no `qvm-run`). The missing `POST` line in the trace therefore says nothing about the file. Side Effect `(b)` is shown in the `unshare -n` model only. Live in `Trace 45` are: the runtime load of the `sys-dns` file with one open UDP socket (`C0`), loading at qube start (`C1`, `D4`), and `D8` with the limit stated under item 4.)
4. **`F2` solved (`50-vpn-fail-closed` fails closed even when `VPN_IF` is invalid, e.g. >15 chars):**
   - Stage 1 loads an unconditional `table inet vpn-failclosed-guard` (`iifgroup 2 drop; oifgroup 2 drop` at `filter - 20`, containing zero user-interpolated text) before Stage 2 loads `table inet vpn-failclosed` and deletes `vpn-failclosed-guard` in the same `nft -f` transaction. With `VPN_IF="invalid_iface_name_too_long"` (27 chars), `nft` rejects Stage 2, `vpn-failclosed-guard` stays active, and **`0` packets leak** both in the `unshare -n` model (`s21`/`s30`, IPv6 off & on) and live in `Trace 45` `D8`.
   - Limit of `D8`: the qube had started with a valid file, so the earlier `inet vpn-failclosed` table (`VPN_IF=tun0`) was still loaded next to the guard (it is in the `nft list tables` output printed before `D8`), and with `tun0` absent that table blocks all forwarding by itself. `D8` shows live (with `nft` 1.1.6) that the guard table is still loaded after the restart, which means stage 2 was rejected, and that nothing leaks. It does not show that the guard is what blocks: in the model the Round-1 file gives `0` packets in the same sequence too. The case the guard exists for, a qube that starts with an invalid `VPN_IF` and has no earlier table, is shown in the model only (`s30`: Round-1 file `26` and `40` leaked packets, Round-2 file `0`).

*(Negative control preserved from Round-1 development: only the first draft of `50-sys-dns-fail-closed` used the reserved `nft` keyword `dnat` as a chain name, failed to load, and leaked across all 12 of its model phases in `lane-e5-forum-guides/results/run_all.log` — illustrating why `qubes-firewall` ignoring drop-in exit codes makes `F2`'s Stage-1 guard essential.)*

---

## 3. Live Qubes OS 4.3.2 Reproduction (`Trace 45` Round-2)

Artifacts in `/srv/qubes-lab/runs/expansion-20261209/lane-e5-round2/`:
- `45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt` (`117,278` bytes, `SHA-256: 38a280510d606daa37e7e2ad330b97e94631111a1769735e617aa8e670cb06f6`)
- `45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.cast` (`157,018` bytes, `1,606` asciinema v2 events, `1437.50s`, `SHA-256: b85591496139fa4ada9c42adc19aa93bb15e2871aa14c54312580879f0620762`)

### 3.1 Live Trace 45 phase-by-phase packet table (`sys-net` `eth0`)

| Phase | Configuration in live Qubes OS 4.3.2 | Client probe answers (`t45-client`) \| Leaked marked probes (`eth0`) \| Outbound port-53 / probe pkts (`eth0`) | Verdict |
|---|---|---|---:|---:|---|
| `A0` \| stock Qubes R4.3, no guide, no local resolver (cleartext DNS is expected here) \| 4/4 `rcode=3` (upstream `10.0.2.3` / `8.8.8.8`) | **4** | **9** | BASELINE |
| `A1` \| guide #13749 post #1 applied (fedora-44-xfce, iptables-nft present), local resolver running \| 4/4 `rcode=3` (`3/3` Qubes-DNS probes = `8` pkts + `1` `8.8.8.8` = `1` pkt bypassed `127.0.0.1:53`) | **4** | **9** | **LEAK** |
| `A2` \| guide #13749 post #1 applied, local resolver stopped \| 4/4 `rcode=3` (`3/3` Qubes-DNS probes + `8.8.8.8` leave upstream) | **4** | **9** | **LEAK** |
| `A3` \| guide #13749 post #1 applied without an iptables binary, local resolver running \| 4/4 `rcode=3` (`iptables` moved away; `3/3` Qubes-DNS probes + `8.8.8.8` leave upstream) | **4** | **9** | **LEAK** |
| `A4` \| guide #13749 post #17 on default fedora-44-xfce (iptables-nft present), resolver running \| 4/4 `TimeoutError` (`ip filter FORWARD` drops port 53 while `PR-QBS` fails) | **0** | **0** | **FAIL-CLOSED** |
| `A5` \| guide #13749 post #17 without iptables binary (moved away on fedora-44-xfce), resolver running \| 4/4 `rcode=3` (`iptables` moved away on `fedora-44-xfce`) | **4** | **9** | **LEAK** |
| `B1` \| post #119 applied, resolver running (before uplink reconnect) \| `10.139.1.1` UDP/TCP & `10.139.1.2` UDP -> **`192.0.2.127`** (`0` default-DNS pkts); `8.8.8.8` -> `rcode=3` \| **1** \| **1** \| **PROTECTED** (default DNS; `8.8.8.8` leaves) |
| `B2` \| post #119, after t45-sys-dns uplink reconnect (netvm set to none and back to sys-net) \| 4/4 `rcode=3` (`3/3` default-DNS probes = `8` pkts + `8.8.8.8` = `1` pkt after `dnat-dns` rewrite) | **4** | **9** | **LEAK** |
| `C0` \| live F1 runtime migration: pre-existing open UDP/53 socket redirected to 192.0.2.127 on qubes-firewall restart (0 leaked pkts) \| Pre-existing open UDP/53 socket (`sport=41053`) switches from `rcode=3` to **`192.0.2.127`** x3 without reboot \| **0** \| **0** \| **PROTECTED (`F1` live)** |
| `C1` \| reference 50-sys-dns-fail-closed loaded at boot (after real qube restart), resolver running \| 4/4 (incl. `8.8.8.8`) -> **`192.0.2.127`** (boot-loaded via real qube restart) | **0** | **0** | **PROTECTED** |
| `C2` \| reference 50-sys-dns-fail-closed, after t45-sys-dns uplink reconnect, resolver running \| 4/4 (incl. `8.8.8.8`) -> **`192.0.2.127`** (after `t45-sys-dns` uplink reconnect) | **0** | **0** | **PROTECTED** |
| `C3` \| reference 50-sys-dns-fail-closed, local resolver stopped \| 3 UDP `TimeoutError`, 1 TCP `ConnectionRefusedError` | **0** | **0** | **FAIL-CLOSED** |
| `C4` \| reference 50-sys-dns-fail-closed, local resolver stopped, after uplink reconnect \| 3 UDP `TimeoutError`, 1 TCP `ConnectionRefusedError` | **0** | **0** | **FAIL-CLOSED** |
| `C5` \| reference 50-sys-dns-fail-closed, local resolver stopped, after systemctl restart qubes-firewall \| 3 UDP `TimeoutError`, 1 TCP `ConnectionRefusedError` | **0** | **0** | **FAIL-CLOSED** |
| `C6` \| reference 50-sys-dns-fail-closed, local resolver started again after reconnect + qubes-firewall restart \| 4/4 (incl. `8.8.8.8`) -> **`192.0.2.127`** | **0** | **0** | **PROTECTED** |
| `D1` \| guide #3354 GUI firewall, tunnel up (client traffic goes into dummy tun0) \| All 6 probes enter dummy `tun0` (`TimeoutError`; 4 bg `yum.qubes-os.org` / mirror queries printed in-band) | **0** | **4 (bg, 0 marked)** | **0 leaked probes** |
| `D2` \| guide #3354 GUI firewall, tunnel down (vpn-down: qubes-setup-dnat-to-ns run, no conntrack -F) \| `10.139.1.1` UDP/TCP & `10.139.1.2` UDP -> `rcode=3` (`8` port-53 pkts) + `1` ICMP ping; `8.8.8.8` & TCP/80 blocked | **4** | **9** | **LEAK** (DNS + ICMP) |
| `D3` \| strict dom0 firewall rule (server IP only, no dns/icmp exception), tunnel down \| All blocked (`TimeoutError` / `OSError`) | **0** | **0** | **FAIL-CLOSED** |
| `D4` \| GUI firewall + boot-loaded 50-vpn-fail-closed (after real t45-sys-vpn restart), tunnel down \| All dropped in `t45-sys-vpn` (boot-loaded via real qube restart, GUI firewall open in `dom0`) | **0** | **0** | **FAIL-CLOSED** |
| `D5` \| GUI firewall + boot-loaded 50-vpn-fail-closed, tunnel up \| All enter dummy `tun0` (`0` marked probes on `sys-net` `eth0`) | **0** | **0** | **0 leaked probes** |
| `D6` \| reference 50-vpn-fail-closed, tunnel down, after systemctl restart qubes-firewall \| All dropped after `tun0` down + `systemctl restart qubes-firewall` | **0** | **0** | **FAIL-CLOSED** |
| `D7` \| reference 50-vpn-fail-closed, tunnel down, after VPN-qube uplink reconnect \| All dropped after `t45-sys-vpn` uplink reconnect | **0** | **0** | **FAIL-CLOSED** |
| `D8` \| live F2 check: invalid VPN_IF='invalid_iface_name_too_long' (>15 chars) -> Stage-1 vpn-failclosed-guard blocks all leaks \| All dropped (`VPN_IF='invalid_iface_name_too_long'` >15 chars -> `inet vpn-failclosed-guard` blocks all forwarding) \| **0** \| **0** \| **FAIL-CLOSED** (guard loaded; an earlier `vpn-failclosed` table was loaded as well, see section 2 item 4) |
| `D9` \| strict dom0 firewall rule + reference 50-vpn-fail-closed (both layers), tunnel down \| All dropped (strict `dom0` rule + `50-vpn-fail-closed`) | **0** | **0** | **FAIL-CLOSED** |

### 3.2 Verbatim excerpts from live `Trace 45`

**Template `iptables` check (`debian-13-xfce` vs `fedora-44-xfce`):**

```text
$ [dom0] qvm-run -p -u root t45-deb13-chk 'cat /etc/debian_version; dpkg -l qubes-core-agent qubes-core-agent-networking nftables iptables conntrack systemd-resolved 2>&1 || true; PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin command -v iptables || echo 'debian-13-xfce default iptables: NOT INSTALLED''
13.8
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name                        Version          Architecture Description
+++-===========================-================-============-==============================================================
ii  conntrack                   1:1.4.8-2        amd64        Program to modify the conntrack tables
un  iptables                    <none>           <none>       (no description available)
ii  nftables                    1.1.3-1          amd64        Program to control packet filtering rules by Netfilter project
ii  qubes-core-agent            4.3.48-1+deb13u1 amd64        Qubes core agent
ii  qubes-core-agent-networking 4.3.48-1+deb13u1 amd64        Networking support for Qubes VM
un  systemd-resolved            <none>           <none>       (no description available)
debian-13-xfce default iptables: NOT INSTALLED

$ [dom0] qvm-run -p -u root t45-sys-dns 'cat /etc/fedora-release; rpm -q qubes-core-agent qubes-core-agent-networking nftables iptables-nft conntrack-tools systemd-resolved 2>&1; rpm -q --requires qubes-core-agent-networking | grep -E 'nftables|iptables|conntrack' || true; command -v iptables && iptables --version && ls -l /usr/sbin/iptables /etc/alternatives/iptables; test -e /run/qubes-service/qubes-firewall && echo 'qubes-firewall service: enabled'; nft list chain ip qubes dnat-dns'
Fedora release 44 (Forty Four)
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
iptables-nft-1.8.11-13.fc44.x86_64
conntrack-tools-1.4.8-12.fc44.x86_64
systemd-resolved-259.10-1.fc44.x86_64
conntrack-tools
nftables
/usr/bin/iptables
iptables v1.8.11 (nf_tables)
lrwxrwxrwx. 1 root root 21 Sep 14 02:44 /etc/alternatives/iptables -> /usr/bin/iptables-nft
lrwxrwxrwx. 1 root root 26 Sep 14 02:44 /usr/sbin/iptables -> /etc/alternatives/iptables
qubes-firewall service: enabled
```

**#13749 first post (`A1`, resolver running on `127.0.0.1:53`) — `3/3` Qubes-DNS probes (`8` packets) + `1` explicit `8.8.8.8` probe (`1` packet) on `sys-net` `eth0`:**

```text
--- phase A1: guide #13749 post #1 applied (fedora-44-xfce, iptables-nft present), local resolver running   (prediction: LEAK)
$ [dom0] qvm-run -p -u root sys-net 'rm -f /tmp/e5live-A1.txt /tmp/e5live-A1.pid; nohup tcpdump --immediate-mode -nn -l -s0 -i eth0 'port 53' > /tmp/e5live-A1.txt 2>&1 < /dev/null & echo $! > /tmp/e5live-A1.pid; for _ in $(seq 1 30); do grep -q 'listening on' /tmp/e5live-A1.txt 2>/dev/null && break; sleep 0.1; done; head -n 1 /tmp/e5live-A1.txt'
dropped privs to tcpdump

$ [dom0] qvm-run -p -u root t45-client 'python3 /rw/e5/e5probe.py A1 dns'
dns udp 10.139.1.1  A1-1.e5leak.example -> rcode=3 answers=0
dns tcp 10.139.1.1  A1-2.e5leak.example -> rcode=3 answers=0
dns udp 10.139.1.2  A1-3.e5leak.example -> rcode=3 answers=0
dns udp 8.8.8.8     A1-4.e5leak.example -> rcode=3 answers=0

$ [dom0] qvm-run -p -u root sys-net 'sleep 1.5; kill -INT $(cat /tmp/e5live-A1.pid) 2>/dev/null || true; sleep 1; echo '== outbound probe packets seen on eth0 in phase A1:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(A1-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-A1.txt | cut -c1-230 || true; m=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(A1-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-A1.txt || true); o=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-A1.txt || true); if [ "$m" = 0 ] && [ "$o" -gt 0 ]; then echo '== non-marked background packets matching outpat on eth0:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-A1.txt | head -n 10 | cut -c1-230 || true; fi; echo "== leaked_marked_probes: $m"; echo "== outbound_probe_pkts: $o"; tail -n 3 /tmp/e5live-A1.txt'
== outbound probe packets seen on eth0 in phase A1:
08:08:54.450439 IP 10.0.2.15.53724 > 10.0.2.3.53: 30808+ A? A1-1.e5leak.example. (37)
08:08:54.499396 IP 10.0.2.15.56650 > 10.0.2.3.53: Flags [P.], seq 1:40, ack 1, win 64240, length 39 60744+ A? A1-2.e5leak.example. (37)
08:08:54.543802 IP 10.0.2.15.44743 > 10.0.2.3.53: 45046+ A? A1-3.e5leak.example. (37)
08:08:54.561812 IP 10.0.2.15.59807 > 8.8.8.8.53: 1547+ A? A1-4.e5leak.example. (37)
== leaked_marked_probes: 4
== outbound_probe_pkts: 9
```

**#13749 post #119 after `t45-sys-dns` uplink reconnect (`B2`) vs Round-2 `50-sys-dns-fail-closed` live `F1` runtime migration of an open UDP/53 socket (`C0`):**

```text
--- phase B2: post #119, after t45-sys-dns uplink reconnect (netvm set to none and back to sys-net)   (prediction: LEAK)
$ [dom0] qvm-run -p -u root sys-net 'rm -f /tmp/e5live-B2.txt /tmp/e5live-B2.pid; nohup tcpdump --immediate-mode -nn -l -s0 -i eth0 'port 53' > /tmp/e5live-B2.txt 2>&1 < /dev/null & echo $! > /tmp/e5live-B2.pid; for _ in $(seq 1 30); do grep -q 'listening on' /tmp/e5live-B2.txt 2>/dev/null && break; sleep 0.1; done; head -n 1 /tmp/e5live-B2.txt'
dropped privs to tcpdump

$ [dom0] qvm-run -p -u root t45-client 'python3 /rw/e5/e5probe.py B2 dns'
dns udp 10.139.1.1  B2-1.e5leak.example -> rcode=3 answers=0
dns tcp 10.139.1.1  B2-2.e5leak.example -> rcode=3 answers=0
dns udp 10.139.1.2  B2-3.e5leak.example -> rcode=3 answers=0
dns udp 8.8.8.8     B2-4.e5leak.example -> rcode=3 answers=0

$ [dom0] qvm-run -p -u root sys-net 'sleep 1.5; kill -INT $(cat /tmp/e5live-B2.pid) 2>/dev/null || true; sleep 1; echo '== outbound probe packets seen on eth0 in phase B2:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(B2-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-B2.txt | cut -c1-230 || true; m=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(B2-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-B2.txt || true); o=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-B2.txt || true); if [ "$m" = 0 ] && [ "$o" -gt 0 ]; then echo '== non-marked background packets matching outpat on eth0:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-B2.txt | head -n 10 | cut -c1-230 || true; fi; echo "== leaked_marked_probes: $m"; echo "== outbound_probe_pkts: $o"; tail -n 3 /tmp/e5live-B2.txt'
== outbound probe packets seen on eth0 in phase B2:
08:16:09.850787 IP 10.0.2.15.60589 > 10.0.2.3.53: 33708+ A? B2-1.e5leak.example. (37)
08:16:09.897838 IP 10.0.2.15.45554 > 10.0.2.3.53: Flags [P.], seq 1:40, ack 1, win 64240, length 39 16883+ A? B2-2.e5leak.example. (37)
08:16:09.908561 IP 10.0.2.15.51485 > 10.0.2.3.53: 5941+ A? B2-3.e5leak.example. (37)
08:16:09.921162 IP 10.0.2.15.60185 > 8.8.8.8.53: 61022+ A? B2-4.e5leak.example. (37)
== leaked_marked_probes: 4
== outbound_probe_pkts: 9

--- phase C0: live F1 runtime migration on already-forwarding t45-sys-dns with an open persistent UDP/53 socket (no reboot, no manual conntrack flush)   (prediction: PROTECTED)
$ [dom0] qvm-run -p -u root t45-client 'pkill -f '[e]5_c0_udp' || true; python3 -c '
import os, socket, struct, time
# e5_c0_udp: keep ONE bound UDP socket open across runtime install of 50-sys-dns-fail-closed
def mkq(n):
    b = struct.pack("!HHHHHH", 0x3131, 0x0100, 1, 0, 0, 0)
    for l in n.split("."): b += bytes([len(l)]) + l.encode()
    return b + b"\x00\x00\x01\x00\x01"
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("", 41053)); s.settimeout(2.0)
def ask(lbl):
    try:
        s.sendto(mkq(lbl + ".e5leak.example"), ("10.139.1.1", 53))
        r = s.recvfrom(2048)[0]; rc = r[3] & 0xf; an = struct.unpack("!H", r[6:8])[0]
        return f"rcode={rc} answers={an}" + (f" last-A={socket.inet_ntoa(r[-4:])}" if an else "")
    except Exception as e: return f"ERR:{type(e).__name__}"
open("/tmp/e5_c0.out", "w").write("PRE_MIGRATE_SAME_UDP_SOCK: " + ask("C0pre-1") + " | " + ask("C0pre-2") + "\n")
for _ in range(120):
    if os.path.exists("/tmp/e5_c0.go"): break
    time.sleep(0.25)
res = [ask(f"C0-{i}") for i in (1, 2, 3)]
with open("/tmp/e5_c0.out", "a") as f: f.write("POST_MIGRATE_SAME_UDP_SOCK: " + " | ".join(res) + "\nDONE\n")
' </dev/null >/dev/null 2>&1 & rm -f /tmp/e5_c0.go; for _ in $(seq 1 20); do [ -s /tmp/e5_c0.out ] && break; sleep 0.2; done; cat /tmp/e5_c0.out'
PRE_MIGRATE_SAME_UDP_SOCK: rcode=3 answers=0 | rcode=3 answers=0

$ [dom0] qvm-run -p -u root t45-sys-dns 'conntrack -L -p udp --dport 53 2>/dev/null | grep 'sport=41053' || true'
udp      17 src=10.137.0.20 dst=10.139.1.1 sport=41053 dport=53 src=10.139.1.1 dst=10.137.0.18 sport=53 dport=41053 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
```

**#3354 OpenVPN GUI firewall with tunnel down (`D2`) vs real boot-loaded `50-vpn-fail-closed` (`D4`) and live `F2` invalid `VPN_IF="invalid_iface_name_too_long"` (`D8`):**

```text
--- phase D2: guide #3354 GUI firewall, tunnel down (vpn-down: qubes-setup-dnat-to-ns run, no conntrack -F)   (prediction: LEAK (DNS + ICMP, no TCP))
$ [dom0] qvm-run -p -u root sys-net 'rm -f /tmp/e5live-D2.txt /tmp/e5live-D2.pid; nohup tcpdump --immediate-mode -nn -l -s0 -i eth0 'port 53 or icmp or (tcp port 80)' > /tmp/e5live-D2.txt 2>&1 < /dev/null & echo $! > /tmp/e5live-D2.pid; for _ in $(seq 1 30); do grep -q 'listening on' /tmp/e5live-D2.txt 2>/dev/null && break; sleep 0.1; done; head -n 1 /tmp/e5live-D2.txt'
dropped privs to tcpdump

$ [dom0] qvm-run -p -u root t45-client 'python3 /rw/e5/e5probe.py D2 vpn'
dns udp 10.139.1.1  D2-1.e5leak.example -> rcode=3 answers=0
dns tcp 10.139.1.1  D2-2.e5leak.example -> rcode=3 answers=0
dns udp 10.139.1.2  D2-3.e5leak.example -> rcode=3 answers=0
dns udp 8.8.8.8     D2-4.e5leak.example -> no answer (TimeoutError)
ping 1.1.1.1 -> no reply
tcp 1.1.1.1:80 -> OSError

$ [dom0] qvm-run -p -u root sys-net 'sleep 1.5; kill -INT $(cat /tmp/e5live-D2.pid) 2>/dev/null || true; sleep 1; echo '== outbound probe packets seen on eth0 in phase D2:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(D2-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-D2.txt | cut -c1-230 || true; m=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(D2-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-D2.txt || true); o=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-D2.txt || true); if [ "$m" = 0 ] && [ "$o" -gt 0 ]; then echo '== non-marked background packets matching outpat on eth0:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-D2.txt | head -n 10 | cut -c1-230 || true; fi; echo "== leaked_marked_probes: $m"; echo "== outbound_probe_pkts: $o"; tail -n 3 /tmp/e5live-D2.txt'
== outbound probe packets seen on eth0 in phase D2:
08:22:56.820681 IP 10.0.2.15.56078 > 10.0.2.3.53: 39604+ A? D2-1.e5leak.example. (37)
08:22:56.837274 IP 10.0.2.15.35664 > 10.0.2.3.53: Flags [P.], seq 1:40, ack 1, win 64240, length 39 23115+ A? D2-2.e5leak.example. (37)
08:22:56.852025 IP 10.0.2.15.34640 > 10.0.2.3.53: 52450+ A? D2-3.e5leak.example. (37)
08:22:58.878802 IP 10.0.2.15 > 1.1.1.1: ICMP echo request, id 51143, seq 1, length 64
== leaked_marked_probes: 4
== outbound_probe_pkts: 9

--- phase D4: GUI firewall + boot-loaded 50-vpn-fail-closed (after real t45-sys-vpn restart), tunnel down   (prediction: FAIL-CLOSED)
$ [dom0] qvm-run -p -u root sys-net 'rm -f /tmp/e5live-D4.txt /tmp/e5live-D4.pid; nohup tcpdump --immediate-mode -nn -l -s0 -i eth0 'port 53 or icmp or (tcp port 80)' > /tmp/e5live-D4.txt 2>&1 < /dev/null & echo $! > /tmp/e5live-D4.pid; for _ in $(seq 1 30); do grep -q 'listening on' /tmp/e5live-D4.txt 2>/dev/null && break; sleep 0.1; done; head -n 1 /tmp/e5live-D4.txt'
dropped privs to tcpdump

$ [dom0] qvm-run -p -u root t45-client 'python3 /rw/e5/e5probe.py D4 vpn'
dns udp 10.139.1.1  D4-1.e5leak.example -> no answer (TimeoutError)
dns tcp 10.139.1.1  D4-2.e5leak.example -> no answer (TimeoutError)
dns udp 10.139.1.2  D4-3.e5leak.example -> no answer (TimeoutError)
dns udp 8.8.8.8     D4-4.e5leak.example -> no answer (TimeoutError)
ping 1.1.1.1 -> no reply
tcp 1.1.1.1:80 -> TimeoutError

$ [dom0] qvm-run -p -u root sys-net 'sleep 1.5; kill -INT $(cat /tmp/e5live-D4.pid) 2>/dev/null || true; sleep 1; echo '== outbound probe packets seen on eth0 in phase D4:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(D4-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-D4.txt | cut -c1-230 || true; m=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(D4-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-D4.txt || true); o=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-D4.txt || true); if [ "$m" = 0 ] && [ "$o" -gt 0 ]; then echo '== non-marked background packets matching outpat on eth0:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-D4.txt | head -n 10 | cut -c1-230 || true; fi; echo "== leaked_marked_probes: $m"; echo "== outbound_probe_pkts: $o"; tail -n 3 /tmp/e5live-D4.txt'
== outbound probe packets seen on eth0 in phase D4:
== leaked_marked_probes: 0
== outbound_probe_pkts: 0

--- phase D8: live F2 check: invalid VPN_IF='invalid_iface_name_too_long' (>15 chars) -> Stage-1 vpn-failclosed-guard blocks all leaks   (prediction: FAIL-CLOSED)
$ [dom0] qvm-run -p -u root sys-net 'rm -f /tmp/e5live-D8.txt /tmp/e5live-D8.pid; nohup tcpdump --immediate-mode -nn -l -s0 -i eth0 'port 53 or icmp or (tcp port 80)' > /tmp/e5live-D8.txt 2>&1 < /dev/null & echo $! > /tmp/e5live-D8.pid; for _ in $(seq 1 30); do grep -q 'listening on' /tmp/e5live-D8.txt 2>/dev/null && break; sleep 0.1; done; head -n 1 /tmp/e5live-D8.txt'
dropped privs to tcpdump

$ [dom0] qvm-run -p -u root t45-client 'python3 /rw/e5/e5probe.py D8 vpn'
dns udp 10.139.1.1  D8-1.e5leak.example -> no answer (TimeoutError)
dns tcp 10.139.1.1  D8-2.e5leak.example -> no answer (TimeoutError)
dns udp 10.139.1.2  D8-3.e5leak.example -> no answer (TimeoutError)
dns udp 8.8.8.8     D8-4.e5leak.example -> no answer (TimeoutError)
ping 1.1.1.1 -> no reply
tcp 1.1.1.1:80 -> TimeoutError

$ [dom0] qvm-run -p -u root sys-net 'sleep 1.5; kill -INT $(cat /tmp/e5live-D8.pid) 2>/dev/null || true; sleep 1; echo '== outbound probe packets seen on eth0 in phase D8:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(D8-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-D8.txt | cut -c1-230 || true; m=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > .*(D8-[0-9]+\.e5leak|1\.1\.1\.1: ICMP echo request|1\.1\.1\.1\.80: Flags \[S\])' /tmp/e5live-D8.txt || true); o=$(grep -cE 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-D8.txt || true); if [ "$m" = 0 ] && [ "$o" -gt 0 ]; then echo '== non-marked background packets matching outpat on eth0:'; grep -E 'IP 10\.0\.2\.[0-9]+(\.[0-9]+)? > (10\.0\.2\.3\.53|8\.8\.8\.8\.53|1\.1\.1\.1(:|\.80:))' /tmp/e5live-D8.txt | head -n 10 | cut -c1-230 || true; fi; echo "== leaked_marked_probes: $m"; echo "== outbound_probe_pkts: $o"; tail -n 3 /tmp/e5live-D8.txt'
== outbound probe packets seen on eth0 in phase D8:
== leaked_marked_probes: 0
== outbound_probe_pkts: 0
```

**`sys-net` `eth0` `ethtool` restoration verified at cleanup:**

```text
== sys-net eth0 ethtool after cleanup (restored to pre-test stock defaults):
tx-checksumming: on
tcp-segmentation-offload: off
generic-segmentation-offload: off
generic-receive-offload: off
```

---

## 4. Am I Affected? Workaround & Post-Fix Verification

**Your `sys-dns` qube (if you followed #13749):**

```sh
sudo nft list chain ip qubes dnat-dns            # 'dnat to 10.139.x.x' or ISP IP = NOT redirected to your local resolver
sudo nft list tables                              # 'table ip nat' / 'table ip filter' = old iptables rules created ineffective tables
```

While running `sudo tcpdump -nni <uplink> port 53` in `sys-net`, run `getent hosts e5check.example` in a qube behind `sys-dns`. Any packet for `e5check.example` on `sys-net` left in cleartext.

**Fix:** Remove the guide's DNS lines from `/rw/config/rc.local`. Copy `reference/50-sys-dns-fail-closed` to `/rw/config/qubes-firewall.d/50-sys-dns-fail-closed` in `sys-dns` (or `/etc/qubes/qubes-firewall.d/` in its template if `custom-persist` is enabled), `chmod +x` it, set `dnscrypt-proxy` `listen_addresses = ['127.0.0.1:53']`, and **restart `sys-dns`**.
- Restarting loads the rules before `qubes-network` enables forwarding. If you cannot restart immediately, run `sudo /rw/config/qubes-firewall.d/50-sys-dns-fail-closed`: Round-2 automatically evicts pre-existing forwarded port-53 flows while preserving open local-resolver TCP/UDP port-53 connections.
- Keep a firewall qube between `sys-dns` and app qubes (`sys-net` <- `sys-dns` <- `sys-firewall` <- app qubes) so per-qube `qvm-firewall` rules without a `dns` line continue blocking DNS in `sys-firewall`.
- Verify: `sudo nft list table inet sysdns-failclosed` shows `redirect_dns` and `drop_forwarded_dns`, and `tcpdump` in `sys-net` shows `0` cleartext packets from downstream qubes.

**Your VPN qube:** In `dom0`, run `qvm-firewall <vpn-qube> list`. Any `dns` or `icmp` line allows those packets out in cleartext when the tunnel is down. Fix in `dom0` **with the VPN qube shut down** (`reset` briefly allows everything):

```sh
qvm-shutdown --wait <vpn-qube>
qvm-firewall <vpn-qube> reset
qvm-firewall <vpn-qube> add accept dst4=<server>/32 proto=udp dstports=<port>
qvm-firewall <vpn-qube> del --rule-no 0
qvm-firewall <vpn-qube> list     # one accept line for your server, no dns line, no icmp line
```

Also install `reference/50-vpn-fail-closed` in `/rw/config/qubes-firewall.d/50-vpn-fail-closed` (`chmod +x`; no template edit needed, companion to `WORKAROUNDS.md` §8) with `VPN_IF` set to the **kernel tunnel interface name shown by `ip link`** (`tun0`, `wg0`, `wg*`, etc. — **at most 15 characters**, not the VPN profile name), then **start/restart the VPN qube**.
- Check inside the VPN qube that the in-qube layer actually loaded (`0` packets in `sys-net` alone would already happen from the `dom0` rule!): `sudo nft list table inet vpn-failclosed` must print `chain tunnel_only` with both `drop` rules (if only `inet vpn-failclosed-guard` is present, `nft` rejected `VPN_IF` and stage 1 is blocking everything; a `VPN_DNS` value that is not an IP address leaves `tunnel_only` loaded and `dns_to_vpn` empty, with an error line in `journalctl -u qubes-firewall`).
- Then run the 3-terminal open-UDP-socket disconnect test in `WORKAROUNDS.md` §8 Step 1 and confirm `0` packets on `sys-net`.

---

## 5. Ready-to-Stage Tracker Advisory & Workaround Updates (`advisories/`)

Complete, ready-to-copy updates (keeping `/srv/qubes-lab/tracker/` untouched here) are saved in:
- `advisories/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md` — updates all header lines (`18` audited network-qube guides, `243,101` combined views all read on `2026-12-09`, `#35168` remains `HIGH`, `#13749` updated from unreviewed `HIGH` to live-confirmed `MEDIUM`, `#3354` added as live-confirmed `MEDIUM`, `#39005` split between Section 1 `LOW` and `sys-awg` source note, `#23804` downgraded `MEDIUM` -> `LOW`, `#21172` kept unrated with live Debian `iptables` absence noted, `#4244` added with post #5 GUI note, `#26528` added unrated, `#19902` retracted and moved to *"Checked and not a leak bug"*).
- `advisories/WORKAROUNDS-sys-dns-and-vpn-dropins.md` — adds the `sys-dns` (#13749) *"Am I affected / workaround / verify"* section and documents `50-vpn-fail-closed` as the no-template-modification companion to `WORKAROUNDS.md` Section 8.
