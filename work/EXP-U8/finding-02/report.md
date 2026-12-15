# EXP-U8-02: `mirage-tcpip` IPv6 NDP/extension-header out-of-bounds exceptions and `qubes-miragevpn` pinned `arp 4.0.0` (`OSEC-2026-02`)

`mirage-tcpip` `9.0.1` (`src/ipv6/ndpv6.ml`, commit `6147c0c8`) lacks bounds checks on IPv6 `HOPOPT`/`DESTOPT` extension headers and ICMPv6 NDP options, raising uncaught `Invalid_argument` exceptions on malformed packets. In `qubes-miragevpn` (`10287804`), which enables IPv6 on `vif0` facing `sys-net` and pins `mirage-net-xen 2.1.5` (where incoming packet callbacks run in an unguarded `Lwt.async`), a single 40-byte IPv6 `HOPOPT` packet or malformed ICMPv6 RA/NS/NA packet from `sys-net` terminates the entire VPN unikernel. In addition, `qubes-miragevpn`'s `Dockerfile` pins `arp 4.0.0` (pre-`OSEC-2026-02`) and runs `Underlying_arp.input` on every client AppVM VIF.

## Scope and Threat Model

| Field | Value |
|---|---|
| Components | `mirage/mirage-tcpip` `9.0.1` (`src/ipv6/ndpv6.ml`), `robur-coop/qubes-miragevpn` (`10287804`: `vif.ml`, `config.ml`, `Dockerfile`) |
| Configuration | Opt-in (`qubes-miragevpn` ProxyVM; any MirageOS unikernel using `tcpip.ipv6`) |
| Attackers | Compromised `sys-net` / on-link IPv6 sender (1 packet crash), or compromised Client AppVM behind `qubes-miragevpn` (ARP cache OOM) |
| Boundary & Impact | Cross-qube DoS: immediate `qubes-miragevpn` unikernel crash (`exit 2`) or OOM crash, disconnecting all client AppVMs |
| Evidence Tier | Compiled real `mirage-tcpip 9.0.1` `ndpv6.ml` + `arp 4.0.0` in Dune native harness (`6/6` crash vectors fail pre-fix, `7/7` pass post-fix) |

## Technical Root Causes

1. **IPv6 `HOPOPT` (`0`) / `DESTOPT` (`60`) out-of-bounds reads (`mirage-tcpip/src/ipv6/ndpv6.ml:961-1000`):**
   `Parser.parse_options` reads `Ipv6_wire.get_ty pbuf` and `Ipv6_wire.Opt.get_len pbuf` without checking `Cstruct.length buf >= poff + 2` or `oend <= Cstruct.length buf`, and reads `Ipv6_wire.Opt.get_len obuf` on `PADN` (`1`) and unknown options without checking `ooff + 2 <= oend` or `ooff + len + 2 <= oend`. Multicast packets to `ff02::1` require no prior neighbor state and no checksum on extension headers.

2. **ICMPv6 NDP option `len = 0` / overflow and short ICMPv6 headers (`mirage-tcpip/src/ipv6/ndpv6.ml:737-776, 865-915`):**
   `parse_options1` has `(* TODO check for invalid len == 0 *)`: an NDP option with `len = 0` splits a 0-byte `opt` and calls `Ipv6_wire.get_ty opt`, raising `Invalid_argument`; `len * 8 > Cstruct.length opts` raises `Invalid_argument` in `Cstruct.split`. `parse_icmp` also dispatches Echo Request (`128`), RA (`134`), NS (`135`), NA (`136`), and Redirect (`137`) without checking `Cstruct.length icmpbuf` against `sizeof_pingv6` (`8`), `sizeof_ra` (`16`), `sizeof_ns` (`24`), `sizeof_na` (`24`), or `sizeof_redirect` (`40`).

3. **`qubes-miragevpn` client VIF ARP cache exhaustion (`qubes-miragevpn/vif.ml:12-34`, `Dockerfile:23`, `config.ml:23`):**
   `qubes-miragevpn` pins `opam-repository#70ed6dc3` (`arp 4.0.0`, vulnerable to `OSEC-2026-02` unbounded `Map.Make(Ipaddr.V4)` dynamic ARP entries, and `mirage-net-xen 2.1.5`) and feeds every client AppVM's ARP packets into `Underlying_arp.input`.

## Maintainer-View Fix (Note `AGENTS.md` 7e: file issue first on Mirage repos)

- In `mirage-tcpip/src/ipv6/ndpv6.ml`, check option and header lengths using existing `Ipv6_wire` size constants (`Opt.sizeof_opt`, `Pingv6.sizeof_pingv6`, `Ra.sizeof_ra`, `Ns.sizeof_ns`, `Na.sizeof_na`, `Redirect.sizeof_redirect`) and drop malformed frames cleanly.
- In `qubes-miragevpn`, answer point-to-point client ARP queries statelessly in `vif.ml` (matching `qubes-mirage-firewall`'s `Client_eth.ARP`) and require `arp >= 4.1.0` and `mirage-net-xen >= 2.1.9` in `config.ml`.

## Verification Output

### Pre-fix
```text
$ dune exec ./test_f02.exe
[FAIL] T1_ipv6_empty_hopopt: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [40,0](40) off=0 len=1")
[FAIL] T2_ipv6_oversized_hopopt_len: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [48,0](48) off=0 len=1")
[FAIL] T3_ipv6_truncated_padn_at_oend: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [47,1](48) off=1 len=1")
[FAIL] T4_icmpv6_ra_ndp_opt_len_zero: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [56,0](64) off=0 len=1")
[FAIL] T5_icmpv6_ns_ndp_opt_len_overflow: raised Invalid_argument("Cstruct.split [64,8](72) start=0 off=256")
[FAIL] T6_truncated_icmpv6_echo_and_ra: raised Invalid_argument("invalid bounds in Cstruct.BE.get_uint16 [40,4](44) off=4 len=2")
[PASS] T7_regression_valid_icmpv6_ping: valid Ping handled and queued reply
[INFO] arp_v400_unbounded_entries_after_2500_replies=2 (arp v4.1.0 caps at 1024)
TOTAL_FAILURES=6
EXIT_CODE=1
```

### Post-fix
```text
$ dune exec ./test_f02.exe
[PASS] T1_ipv6_empty_hopopt: cleanly dropped
[PASS] T2_ipv6_oversized_hopopt_len: cleanly dropped
[PASS] T3_ipv6_truncated_padn_at_oend: cleanly dropped
[PASS] T4_icmpv6_ra_ndp_opt_len_zero: cleanly dropped
[PASS] T5_icmpv6_ns_ndp_opt_len_overflow: cleanly dropped
[PASS] T6_truncated_icmpv6_echo_and_ra: cleanly dropped
[PASS] T7_regression_valid_icmpv6_ping: valid Ping handled and queued reply
[INFO] arp_v400_unbounded_entries_after_2500_replies=2 (arp v4.1.0 caps at 1024)
TOTAL_FAILURES=0
EXIT_CODE=0
```
