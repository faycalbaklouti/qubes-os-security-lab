# Independent Round-2 Adversarial Verification — Lane E5 (`lane-e5-round2`)

- **Reviewer:** `gemini/gemini-4-carbon` (independent Round-2 adversarial verifier)
- **Date:** 2026-12-09
- **Target (read-only):** `/srv/qubes-lab/runs/expansion-20261209/lane-e5-round2/`
- **Round-1 Baselines Checked:**
  - `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e5/review.md`
  - `/srv/qubes-lab/runs/expansion-20261209/verify-fable-e5/review.md`
- **Verifier Workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e5-r2/`
- **Overall Round-2 Verdict:** **`PASS`** (All Round-1 Fable `F1`–`F8` and Carbon findings are resolved; both hardened fail-closed reference scripts pass static analysis and hostile `unshare -n` multi-namespace testing across all edge cases; re-recorded `Trace 45` `.txt`/`.cast` passes SHA-256, v2 monotonic timestamp, byte-parity, 24-phase packet-count, zero-hidden-assistance, and secret/identifier audits with zero discrepancies).

---

## Executive Summary

| Verification Area | Sub-Verdict | Independent Evidence (`verify-carbon-e5-r2/`) |
|---|---|---|
| **1. Hardened Reference Scripts (`reference/50-sys-dns-fail-closed` & `reference/50-vpn-fail-closed`)** \| **PASS (`26/26` assertions)** \| `test_r2_dropins.sh` (`test_r2_dropins.log`): `sh -n`, `dash -n`, `bash -n`, `shellcheck -s sh`, and `shellcheck` pass with 0 warnings; idempotent load across `qubes-ipv6-disabled.nft` (with & without `antispoof`) and `qubes-ipv6.nft`; exact RFC-5952 IPv4/IPv6/`peer`/alias/loopback address parity between `ip -o addr show` and `conntrack -L -f ipv4`/`ipv6` (`0` false evictions); confirmed `F1` eviction of live `[OFFLOAD]` IPv4 & IPv6 TCP+UDP flows from `flowtable qubes-accel` (`0` leaked packets); confirmed Side Effect `(a)` (`4/4` IPv4/IPv6 UDP+TCP ProxyVM local `OUTPUT` sessions preserved across 2 reloads) and Side Effect `(b)` (open DNATed & direct IPv4/IPv6 local-resolver TCP/53 sockets and `sys-dns` `OUTPUT` TCP/53 socket preserved across reload & migration); confirmed `F2` invalid >15-char `VPN_IF` (`wireguard-mullvad-se1`) fails closed via `inet vpn-failclosed-guard` (`exit=1`, `0` leaked packets) and recovers atomically when valid `VPN_IF="wg*"` loads; confirmed `VPN_IF="wg*"` wildcard forwards IPv4 tunnel traffic via `wg0-mullvad`, blocks IPv6 cleartext leaks on `eth0`, and blocks all IPv4/IPv6 traffic on tunnel teardown (`0` leaked packets). |
| **2. Re-Recorded Live `Trace 45` (`45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.{txt,cast}`)** \| **PASS (`24/24` phases)** \| `independent_audit.py` (`independent_audit.log`): `28/28` `SHA256SUMS.txt` entries verified; `.cast` (`157,018` bytes, `1,606` events, `0.0s` -> `1437.4961s`) is valid asciinema v2 with strictly monotonic timestamps (`0` backwards steps) and exact byte-for-byte parity with `.txt` (`117,278` bytes, `0` CR bytes, `0` ANSI escapes) and `live/live-forum-dns-vpn-20261209T080504Z.txt`; all `24` phases (`A0`–`D9`) independently recounted and match `summary.tsv`, `report.md`, `SUMMARY.md`, and `advisories/*`; all 5 verbatim excerpt blocks in `report.md` §3.2 match `.txt` line-for-line; `run_live_trace_forum_dns_vpn.sh` inspected line-by-line confirming `0` silent `vm_quiet` helpers, `0` artificial `conntrack -F` calls, and verified restoration of `sys-net` `eth0` `tx-checksumming: on` + `remaining_t45=0`; `0` secrets, host IPs, instance IDs, UUIDs, or `/srv/qubes-lab` paths in `.txt`/`.cast`/`advisories/*`. |
| **3. Round-1 Carbon & Fable (`F1`–`F8`) Text/Scope Corrections (`report.md`, `SUMMARY.md`, `advisories/*`)** \| **PASS** \| All Round-1 Carbon items (`#39005` two-setup split with `sys-awg` unrated/source-only per claim bar, `#21172` removal of Debian-commenter error & unrated Debian model note, `#13749` post #17 minimal-template & single-qube disclosure, `#4244` RPM+DEB `iptables` dependency, `SUMMARY.md` §5 reference) and all Round-1 Fable items (`F1`–`F8`, `#13749` `MEDIUM`, `#3354` `MEDIUM`, `3/3` Qubes-DNS vs `4/4` probe phrasing, Dec 2023 thread citations, post `#21` & post `#153` `rc.local` boot-window coverage, `#23804` `MEDIUM`->`LOW` downgrade wording, `#25107` removal of unrun uplink-reattach claim, truthful `dom0` package freshness note, `18`-guide `243,101` view sum) verified accurate and consistent across all deliverables. |

---

## 1. Independent `unshare -n` Adversarial Testing of `reference/50-sys-dns-fail-closed` and `reference/50-vpn-fail-closed`

Executed in `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e5-r2/test_r2_dropins.sh` (`26/26` assertions passing, `0` leftover namespaces) against unmodified `qubes-core-agent-linux` `v4.3.48` rulesets (`qubes-antispoof.nft`, `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-ipv6-disabled.nft`, and `vif-route-qubes`'s `table inet qubes-nat-accel` / `flowtable qubes-accel`):

1. **Static analysis (`sh -n`, `dash -n`, `bash -n`, `shellcheck`):**
   - `reference/50-sys-dns-fail-closed` (`SHA-256: 70fcec3369502327a2af5b2f576238423719d370cf5ad8030c6fda4f95283001`) and `reference/50-vpn-fail-closed` (`SHA-256: 7eefb106bdc080145a070f06abdd32d543a6119e3756ef113734d6e354476fb9`) both pass `sh -n`, `dash -n`, `bash -n`, `shellcheck -s sh`, and default `shellcheck` with **0 errors and 0 warnings**.
   - Both load cleanly (`exit=0`) under `dash` and `bash` across all three Qubes R4.3 base ruleset configurations (`qubes-ipv4.nft + qubes-ipv6-disabled.nft` without `antispoof`, with `antispoof`, and `qubes-antispoof.nft + qubes-ipv4.nft + qubes-ipv6.nft`). Double execution keeps `ip qubes custom-input` `sysdns-failclosed` rule count at `1` (idempotent).

2. **IPv4 & IPv6 address parsing parity (`ip -o addr show` vs `conntrack -L` and `conntrack -D`):**
   - Configured a test namespace with `/32` Qubes addresses (`10.137.0.10/32`), secondary labeled aliases (`10.137.0.99/24 label v0:alias`), OpenVPN-style IPv4 point-to-point `peer` addresses (`10.8.0.6 peer 10.8.0.5/32`), secondary loopback (`127.0.0.53/8`), uppercase non-canonical IPv6 (`FD09:0024:00EF:0000:0000:0000:0A89:000A/64`), RFC 5952 §4.2.2 single-zero-group IPv6 (`2001:0db8:0000:0001:0001:0001:0001:0001/64`), RFC 5952 §4.2.3 equal-zero-run IPv6 (`2001:0db8:0000:0000:0001:0000:0000:0001/64`), IPv6 point-to-point `peer` (`fd00:1234::2 peer fd00:1234::1/128`), and `::1/128`.
   - Verified that `ip -o addr show | awk '{sub(/\/.*/, "", $4); print $4}'` and `conntrack -L -f ipv4` / `conntrack -L -f ipv6` both canonicalize via glibc `inet_ntop()`, producing **100% identical strings** (`FALSE_EVICTIONS_V4=[]`, `FALSE_EVICTIONS_V6=[]`).
   - Verified directly in `unshare -n` that `conntrack -D -p "$proto" -s "$osrc" -r "$rsrc" --dport 53` and `conntrack -D -s "$osrc" -r "$rsrc"` auto-detect `AF_INET6` when given IPv6 addresses and cleanly delete matching IPv4 and IPv6 conntrack entries (`rc=0`).

3. **`F1` flowtable (`qubes-accel`) eviction + Side Effect `(b)` local TCP/53 & `OUTPUT` preservation (`50-sys-dns-fail-closed`, Test `3A`):**
   - Established 7 concurrent active flows before loading `50-sys-dns-fail-closed`: forwarded client IPv4 UDP/53 to `10.139.1.1` and `8.8.8.8`, forwarded client IPv4 TCP/53 to `10.139.1.1`, forwarded client IPv6 UDP/53 and TCP/53 to `[2001:4860:4860::8888]:53`, direct local client IPv4 TCP/53 (`10.137.0.10:53`) and IPv6 TCP/53 (`[fd09:24ef:4179::10]:53`), plus `sys-dns`'s own local `OUTPUT` TCP/53 connection to upstream (`10.0.2.3:53`).
   - Confirmed in `conntrack -L` that the forwarded TCP and UDP flows entered `[OFFLOAD]` (`v4=5`, `v6=2`) on `flowtable qubes-accel`.
   - Executed `dash reference/50-sys-dns-fail-closed` at runtime without restarting the namespace or running `conntrack -F`:
     - **`0` post-mitigation client DNS packets leaked** on the upstream link (`got=0`).
     - Both pre-existing open client IPv4 UDP sockets (`10.139.1.1:53` and `8.8.8.8:53`) switched immediately from upstream `198.51.100.53` to local `192.0.2.127`; pre-existing forwarded IPv4 TCP/53 reset (`ConnectionResetError`) and pre-existing forwarded IPv6 UDP/TCP/53 timed out (`TimeoutError`) with `0` upstream packets.
     - **Side Effect `(b)` verified:** both direct local TCP/53 sockets (`10.137.0.10:53` and `[fd09:24ef:4179::10]:53`), a DNATed `10.139.1.1:53 -> 127.0.0.1:53` TCP/53 socket across a second runtime reload, and `sys-dns`'s own `OUTPUT` TCP/53 socket all stayed alive on their original file descriptors (`192.0.2.127` / `198.51.100.53`).

4. **`F1` flowtable eviction + Side Effect `(a)` ProxyVM `OUTPUT` preservation + `F2` invalid `VPN_IF` + `VPN_IF="wg*"` wildcard (`50-vpn-fail-closed`, Test `3B`):**
   - Established 4 forwarded client `[OFFLOAD]` flows (IPv4 UDP+TCP to `1.1.1.1:9000`, IPv6 UDP+TCP to `[2001:db8:80::80]:9000`; confirmed `[OFFLOAD]` `v4=2`, `v6=2`) alongside 4 ProxyVM local `OUTPUT` VPN-daemon sessions (IPv4 UDP `:51820` + TCP `:8443` to `198.51.100.1`, IPv6 UDP `:51820` + TCP `:8443` to `[2001:db8:2::3]`).
   - **`F2` + `F1` runtime test:** Ran `VPN_IF="wireguard-mullvad-se1" dash reference/50-vpn-fail-closed` (21 chars > 15-char `IFNAMSIZ` limit). Script exited `1` with diagnostic stderr, `table inet vpn-failclosed-guard` remained active at `priority filter - 20`, pre-existing `[OFFLOAD]` client flows were evicted, and **`0` client packets leaked** (`u4`, `t4`, `u6`, `t6`, IPv4 ping, and IPv6 ping all blocked).
   - **Transition to valid wildcard `VPN_IF="wg*"` + Side Effect `(a)` check:** Re-ran `VPN_IF="wg*" VPN_DNS="10.64.0.1" dash reference/50-vpn-fail-closed`. Stage 2 atomically removed `inet vpn-failclosed-guard` and loaded `inet vpn-failclosed`. With tunnel down, **`0` client packets leaked**. Unsolicited server-to-ProxyVM UDP and TCP pushes then arrived intact on **all `4/4` (`v4_udp`, `v4_tcp`, `v6_udp`, `v6_tcp`) ProxyVM local `OUTPUT` sessions** (proving `ip qubes input` / `ip6 qubes input` `ct state related,established` state was preserved across both drop-in executions).
   - **`VPN_IF="wg*"` tunnel UP, IPv6 leak block, tunnel teardown, & invalid `VPN_DNS`:** Brought up an IPv4 tunnel interface named `wg0-mullvad` while the IPv6 default route still pointed out cleartext `eth0`. Client IPv4 DNS succeeded through `wg0-mullvad` (`198.51.100.53`), client IPv6 DNS attempting to exit `eth0` was dropped (`TimeoutError`), and **`0` non-tunnel cleartext packets** crossed `eth0`. After `ip link del wg0-mullvad` and an invalid `VPN_DNS="not_an_ip"` reload (`exit=1`, `tunnel_only` drop rules preserved), all IPv4 and IPv6 probes failed closed with **`0` leaked packets**.
   - Also independently recounted `lane-e5-round2/logs/netns-all-phases.tsv`: **`270` data rows**, with **`127/127` (`100%`) `proposed` `expect=noleak` phases passing with `leakpkts(prx-uplink)=0` and `leakpkts(sys-net-uplink)=0`**.

---

## 2. Audit of Re-Recorded `45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.{txt,cast}`

1. **`SHA256SUMS.txt` & artifact integrity:**
   - `sha256sum -c SHA256SUMS.txt` passes for all **`28/28`** listed files.
   - `reference/50-sys-dns-fail-closed` (`70fcec3369502327…`) and `reference/50-vpn-fail-closed` (`7eefb106bdc08014…`) are byte-for-byte identical across `reference/`, `tests/fable-harness/dropins-proposed/`, `live/payload-20261209T080504Z/`, and the `# push` SHA-256 lines logged inside `Trace 45`.

2. **Asciinema v2 `.cast` validity & byte-for-byte `.txt` parity:**
   - `.cast` (`157,018` bytes, `SHA-256: b85591496139fa4ada9c42adc19aa93bb15e2871aa14c54312580879f0620762`): valid v2 header (`{"version": 2, "width": 140, "height": 44, "timestamp": 1796803504, "title": "45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump"}`) followed by `1,606` `[ts, "o", text]` events with strictly non-decreasing monotonic timestamps from `0.0s` to `1437.4961s` (~24.0 minutes).
   - Reconstructing `"".join(ev[2] for ev in events[1:]).replace("\r\n", "\n").encode("utf-8")` matches `.txt` (`117,278` bytes, `1,605` lines, `SHA-256: 38a280510d606daa37e7e2ad330b97e94631111a1769735e617aa8e670cb06f6`), `live/live-forum-dns-vpn-20261209T080504Z.txt`, and `logs/record_trace_45.stdout.log` **byte for byte** (`0` `\r` bytes, `0` ANSI escape sequences).

3. **All 24 live phase packet counts (`A0`–`D9`) & verbatim excerpts:**
   - Independently parsed every `--- phase <TAG>:` section in `.txt` (`independent_audit.py`) and verified `100%` agreement across the printed `tcpdump` lines, `leaked_marked_probes`, `outbound_probe_pkts`, the in-trace summary block, `live-forum-dns-vpn-20261209T080504Z.summary.tsv`, `report.md` (§1 & §3.1), `SUMMARY.md` (§2 & §3), and `advisories/*`:
     - `A0`, `A1`, `A2`, `A3`, `A5`, `B2`: `4` marked probes, `9` outbound port-53 packets (`3/3` Qubes-DNS queries = `8` packets + `1` explicit `8.8.8.8` query = `1` packet; `17` bidirectional packets captured).
     - `A4` (#13749 post #17 on default `fedora-44-xfce` with `iptables-nft`): `0` marked probes, `0` outbound packets (`0 packets captured`, DNS fails closed).
     - `B1` (#13749 post #119 before uplink reconnect): `1` marked probe, `1` outbound packet (explicit `8.8.8.8` only; all `3/3` Qubes-DNS queries answered `192.0.2.127` locally).
     - `C0` (live `F1` runtime migration on `t45-sys-dns` with pre-existing `[OFFLOAD]` UDP/53 socket `sport=41053` across `systemctl restart qubes-firewall`, no reboot, no manual `conntrack` flush): socket switches from `rcode=3` to `192.0.2.127` x3, `0` marked probes, `0` outbound packets (`0 packets captured`).
     - `C1`–`C6` (`50-sys-dns-fail-closed` boot-loaded via real qube restart, uplink reconnect, resolver stopped, reconnect while stopped, `qubes-firewall` restart while stopped, resolver restarted): `0` marked probes, `0` outbound packets (`0 packets captured`) in all 6 phases.
     - `D1` (#3354 GUI firewall, dummy `tun0` up): `0` marked probes, `4` non-marked background packets (`yum.qubes-os.org` and `mirror.servaxnet.com` printed verbatim in-band in Round 2, `8 packets captured`).
     - `D2` (#3354 GUI firewall, `tun0` down, no `conntrack -F`): `4` marked probes, `9` outbound packets (`3` Qubes-DNS queries = `8` port-53 packets + `1` ICMP echo request to `1.1.1.1`; `16 packets captured`; `8.8.8.8` and TCP/80 blocked).
     - `D3` (strict `dom0` rule) & `D4`–`D9` (`50-vpn-fail-closed` boot-loaded via real `t45-sys-vpn` restart in `D4`, tunnel up `D5`, tunnel down + `qubes-firewall` restart `D6`, uplink reconnect `D7`, live `F2` invalid `VPN_IF='invalid_iface_name_too_long'` >15 chars `D8`, and paired with strict `dom0` rule `D9`): `0` marked probes, `0` outbound packets (`0 packets captured`) in every phase.
   - All 5 verbatim excerpt blocks in `report.md` §3.2 match `Trace 45` `.txt` line for line (`missing=[]`).
   - Note on auxiliary non-phase checks in `Trace 45`: the auxiliary `e5_tcp53` background process between `C2` and `C3` exited with its `qvm-run` session, and the auxiliary `sport=51820` UDP send before `D6` ran prior to `ip link del tun0` and timed out; `report.md` §2 (lines 59 & 62) explicitly and accurately discloses both so Side Effects `(a)` and `(b)` are claimed strictly as `unshare -n` model proofs (`s23` and `s16`), never overclaimed as live proofs.

4. **Zero hidden lab assistance & verified cleanup:**
   - Line-by-line audit of `run_live_trace_forum_dns_vpn.sh` confirms `vm_quiet` and artificial `conntrack -F` calls are completely gone: every `dom0` / `qvm-run` command (including `ethtool -K` offload adjustments, readiness polls, `xl domid`, and `grep -nH '\[lab-' /rw/e5/13749-post*.sh`) is echoed verbatim into `.txt` and `.cast`.
   - At cleanup (trace lines `1536`–`1578`), all throwaway qubes and `/tmp/e5live-*` files are removed (`remaining_t45=0`), `sys-net` `eth0` is restored to its pre-test stock state (`tx-checksumming: on`, `tso/gso/gro: off`) and verified verbatim, and `sys-firewall` `netvm` is verified unchanged at `sys-net`.

5. **Zero secrets, host IPs, instance IDs, UUIDs, or host paths:**
   - Scanned all 9 publishable deliverables against all `secret_scan.py` regexes, live host metadata identifiers, EC2 resource-ID patterns, UUID regexes, and public-IPv4 filters: **`0` hits** (`independent_audit.log`). Zero `/srv/qubes-lab` host paths appear in `Trace 45` `.txt`/`.cast` or `advisories/*.md`.

---

## 3. Verification of All Round-1 Carbon & Fable (`F1`–`F8`) Corrections

| Round-1 Finding | Status in `lane-e5-round2` (`report.md`, `SUMMARY.md`, `advisories/*`) |
|---|---|
| **Carbon `#39005`** (two setups in post #1) \| **VERIFIED:** `report.md` (Row 10 & §5), `SUMMARY.md` (§3), and `advisories/02-HIGH-...` (Row 5) split Section 1 (`sys-amnezia` GUI app with IPv4+IPv6 `nft` kill switch -> fails closed, downgraded `MEDIUM` -> `LOW`, no leak found, single layer) from post #1's separate `sys-awg` CLI section (`awg-quick up awg0` in `rc.local` without a kill switch -> source-only note, unrated / no security impact demonstrated). |
| **Carbon `#21172`** (remove Debian-commenter error; template split) \| **VERIFIED:** Removed *"though commenters asked about Debian"*; accurately cites post #7's quoted Debian 12 remark and post #5's `wg-quick` `iptables` hooks; rates `fedora-44-xfce` `LOW` (fails closed, default DNS broken) and keeps Debian / missing-`iptables` **`not rated` (`no security impact demonstrated end to end`)**. |
| **Carbon `#13749` & `#4244` & `SUMMARY.md` §5** \| **VERIFIED:** `#13749` Row 1 & Row 4 note R4.1 `fedora-36-minimal` / `fedora-37-minimal`, single-qube live `A4`–`A5`, and `fedora-44-minimal` not installed in lab; `#4244` notes RPM+DEB `iptables` dependency; `SUMMARY.md` points to `report.md` section 5. |
| **Fable `F1` & `F2`** (flowtable eviction + invalid `VPN_IF` guard + live re-run) \| **VERIFIED:** Both reference drop-ins updated (with local-IP-preserving conntrack eviction solving Side Effects `(a)` & `(b)` plus Stage-1 `inet vpn-failclosed-guard`), re-tested across `270` `unshare -n` phases, and re-recorded live in `Trace 45` (`C0`–`C6`, `D4`–`D9`, including live `C0` `F1` migration, `D4` boot load, and `D8` `F2` invalid `VPN_IF`). |
| **Fable `F3`** (complete user instructions & `WORKAROUNDS` companion) \| **VERIFIED:** `report.md` §4 and `advisories/WORKAROUNDS-sys-dns-and-vpn-dropins.md` include `qvm-shutdown --wait` before `qvm-firewall reset`, `ip link` <=15-char `VPN_IF` warning, mandatory qube restart (plus runtime fallback), `sudo nft list table` verification, `sys-net <- sys-dns <- sys-firewall <- app qubes` topology note, `custom-persist` template path, and relationship to `WORKAROUNDS.md` §8 Step 1. |
| **Fable `F4`** (truthful package freshness & zero hidden lab assistance) \| **VERIFIED:** Explicitly states `dom0` lacked QSB-126/127/128 packages and had no repo check (`Trace 45` is **not** labeled `"latest + security-testing"`), distinguishes tag `v4.3.48` git files from installed package files, removes all silent helpers, prints `D1`'s 4 background packets in-band, and restores `sys-net` `eth0` offloads. |
| **Fable `F5` & `#13749` `MEDIUM`** (precision & severity calibration) \| **VERIFIED:** `#13749` rated **`MEDIUM`** (downgraded from first-pass `HIGH`) and `#3354` rated **`MEDIUM`**; `#13749` post #1 and post #119 report `3/3` Qubes-DNS probes (`8` packets) separately from explicit `8.8.8.8` (`1` packet) and cite Dec 2023 thread posts `#44`–`#51`, `#52`, `#65`, `#75`; `#4244` cites post #5 GUI advice & post #28; `#25107` drops unrun uplink re-attach; `#23804` explicitly states `MEDIUM` -> `LOW` downgrade. |
| **Fable `F6`, `F7`, `F8`** (`#13749` post #21 & `rc.local` boot window, counts, advisory headers) \| **VERIFIED:** Post #21 (`s61`) and `rc.local` startup window (`s62`, post #153) modelled and documented; `11` forum topics / `17` variants and `dnat`-only negative control fixed; verbatim `t45-deb13-chk` quoting fixed; `advisories/02-HIGH-...` header updated to `18` audited guides / `243,101` views on `2026-12-09` (`23` topics / `285,557` total views). |

---

## Read-Only Non-Modification & Cleanliness Attestation

- `/srv/qubes-lab/runs/expansion-20261209/lane-e5-round2/SHA256SUMS.txt`: `28/28 OK` after completion of all tests.
- `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, `dom0`, and `lane-e5-forum-guides/`: untouched.
- Leftover test network namespaces on remote host: `0`.
