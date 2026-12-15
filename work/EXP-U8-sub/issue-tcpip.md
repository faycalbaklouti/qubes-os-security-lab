`Ndpv6.handle` raises `Invalid_argument` (from Cstruct) on several truncated or malformed IPv6/ICMPv6 packets instead of dropping them. `Ipv6.input` calls it without a handler, so the exception goes to whatever runs the network driver's receive callback.

I found this with a small harness that compiles `ndpv6.ml`, `ipv6_wire.ml` and the checksum code from `main` (`6147c0c`), builds each packet (with a correct ICMPv6 checksum where it has one) and calls `Ndpv6.handle` on a fresh context:

| Packet | Exception on `main` |
|---|---|
| IPv6 with next header 0 (hop-by-hop) and an empty payload | `Invalid_argument("invalid bounds in Cstruct.get_uint8 [40,0](40) off=0 len=1")` |
| hop-by-hop header whose length runs past the end of the packet | `Invalid_argument("invalid bounds in Cstruct.get_uint8 [48,0](48) off=0 len=1")` |
| destination options header ending in a PadN option cut after its type byte | `Invalid_argument("invalid bounds in Cstruct.get_uint8 [47,1](48) off=1 len=1")` |
| router advertisement with an option whose length byte is 0 | `Invalid_argument("invalid bounds in Cstruct.get_uint8 [56,0](64) off=0 len=1")` |
| neighbor solicitation with an option length past the end | `Invalid_argument("Cstruct.split [64,8](72) start=0 off=256")` |
| 4-byte echo request, or 8-byte router advertisement | `Invalid_argument("invalid bounds in Cstruct.BE.get_uint16 [40,4](44) off=4 len=2")` |

A valid echo request to the link-local address still gets its reply, as a control.

What this does to a running unikernel depends on the driver. In mirage-net-xen 2.1.9 the receive callback runs inside a `Lwt.catch` that logs and drops the frame, so there it costs a log line per packet. mirage-net-xen 2.1.5, which robur-coop/qubes-miragevpn still pins, runs the callback with `Lwt.async`, so the exception goes to `Lwt.async_exception_hook`. I haven't run either case in a unikernel, and I haven't looked at other network drivers.

I'm opening this as an issue first and won't send a PR unless you'd like one. The harness, the full output and the bounds checks I used to make all six cases drop cleanly are here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a6436421ae6baa7648d140ff70ef8725ce5a610/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md (the `ndpv6-*` files; the netif files in the same folder belong to a separate mirage-net-xen issue).

<details><summary>Harness output, main and with the bounds checks</summary>

```
# mirage-tcpip: 6147c0c80cfb5c16ac033e04bd2b8b7843a48cec Merge pull request #543 from hhugo/ipv6-ra-fixes

## A. mirage-tcpip main, unmodified ndpv6.ml
$ dune exec ./test_ndpv6.exe
[FAIL] T1_ipv6_empty_hopopt: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [40,0](40) off=0 len=1")
[FAIL] T2_ipv6_oversized_hopopt_len: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [48,0](48) off=0 len=1")
[FAIL] T3_ipv6_truncated_padn_at_oend: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [47,1](48) off=1 len=1")
[FAIL] T4_icmpv6_ra_ndp_opt_len_zero: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [56,0](64) off=0 len=1")
[FAIL] T5_icmpv6_ns_ndp_opt_len_overflow: raised Invalid_argument("Cstruct.split [64,8](72) start=0 off=256")
[FAIL] T6_truncated_icmpv6_echo_and_ra: raised Invalid_argument("invalid bounds in Cstruct.BE.get_uint16 [40,4](44) off=4 len=2")
[PASS] T7_regression_valid_icmpv6_ping: valid Ping handled and queued reply
TOTAL_FAILURES=6
EXIT_CODE=1

## B. with the bounds checks from ndpv6-bounds.patch
$ dune exec ./test_ndpv6.exe
[PASS] T1_ipv6_empty_hopopt: cleanly dropped
[PASS] T2_ipv6_oversized_hopopt_len: cleanly dropped
[PASS] T3_ipv6_truncated_padn_at_oend: cleanly dropped
[PASS] T4_icmpv6_ra_ndp_opt_len_zero: cleanly dropped
[PASS] T5_icmpv6_ns_ndp_opt_len_overflow: cleanly dropped
[PASS] T6_truncated_icmpv6_echo_and_ra: cleanly dropped
[PASS] T7_regression_valid_icmpv6_ping: valid Ping handled and queued reply
TOTAL_FAILURES=0
EXIT_CODE=0
```

</details>

Written with AI assistance.
