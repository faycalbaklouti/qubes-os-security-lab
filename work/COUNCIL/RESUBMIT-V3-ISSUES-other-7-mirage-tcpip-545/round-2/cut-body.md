The IPv6 stack raises an exception on some malformed packets instead of dropping them. A Cstruct bounds check in `Ndpv6.handle` raises `Invalid_argument` on six kinds of truncated or malformed IPv6/ICMPv6 packets. `Ipv6.input` calls it without a handler (https://github.com/mirage/mirage-tcpip/blob/6147c0c80cfb5c16ac033e04bd2b8b7843a48cec/src/ipv6/ipv6.ml#L98-L100), so the exception reaches the caller of the network driver's receive callback. Any such packet reaching an IPv6-enabled unikernel's interface triggers this.

Failing cases:

- IPv6 with next header 0 (hop-by-hop) and an empty payload
- a hop-by-hop header whose length field runs past the end of the packet
- a destination options header ending in a PadN option cut after its type byte
- a router advertisement with an NDP option whose length byte is 0
- a neighbor solicitation with an NDP option length past the end of the packet
- a 4-byte ICMPv6 echo request, or an 8-byte router advertisement

A dune harness compiles the unchanged IPv6 and checksum code from main, builds each packet with a valid ICMPv6 checksum where applicable, and calls `Ndpv6.handle` on a fresh context. The stack queued a reply to a valid echo request to the link-local address. I didn't test in a unikernel or on Xen. From source alone, mirage-net-xen 2.1.9 runs the receive callback inside `Lwt.catch` and logs "Callback FAILED with exception" (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L861-L873), so each such packet probably produces one error log line. I did not look at other drivers.

I expect `Ipv6.input` to drop these packets like other bad input. I know of no workaround in mirage-tcpip itself. I checked main at 6147c0c, not older releases. The harness (`ndpv6-harness/`) and the full log are in the `ndpv6-*` files at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md.

<details><summary>Harness output on main</summary>

```
# mirage-tcpip: 6147c0c80cfb5c16ac033e04bd2b8b7843a48cec Merge pull request #543 from hhugo/ipv6-ra-fixes
$ dune exec ./test_ndpv6.exe
[FAIL] T1_ipv6_empty_hopopt: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [40,0](40) off=0 len=1")
[FAIL] T2_ipv6_oversized_hopopt_len: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [48,0](48) off=0 len=1")
[FAIL] T3_ipv6_truncated_padn_at_oend: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [47,1](48) off=1 len=1")
[FAIL] T4_icmpv6_ra_ndp_opt_len_zero: raised Invalid_argument("invalid bounds in Cstruct.get_uint8 [56,0](64) off=0 len=1")
[FAIL] T5_icmpv6_ns_ndp_opt_len_overflow: raised Invalid_argument("Cstruct.split [64,8](72) start=0 off=256")
[FAIL] T6_truncated_icmpv6_echo_and_ra: raised Invalid_argument("invalid bounds in Cstruct.BE.get_uint16 [40,4](44) off=4 len=2")
[PASS] T7_regression_valid_icmpv6_ping: valid Ping handled and queued reply
TOTAL_FAILURES=6
```

</details>

Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.
