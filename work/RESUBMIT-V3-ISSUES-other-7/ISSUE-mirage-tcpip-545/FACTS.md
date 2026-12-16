# FACTS: mirage/mirage-tcpip#545 (existing issue, body rewritten in place; title kept: "Ndpv6.handle raises Invalid_argument on some malformed IPv6/ICMPv6 packets [bug:low]")

Kind: bug, priority low. No security claim, no security-grounds paragraph.
Audience: mirage-tcpip maintainers (hannesm, reynir, dinosaure, hhugo). Their own issues are a few sentences of plain prose, no headings.

- What happens (sentence 1 in plain words, e.g. the IPv6 stack raises an exception instead of dropping some malformed packets; the function names come in sentence 2): `Ndpv6.handle` raises `Invalid_argument` (from Cstruct bounds checks) on six kinds of truncated or malformed IPv6/ICMPv6 packets, instead of dropping them.
- Where it surfaces: `Ipv6.input` calls `Ndpv6.handle` without a handler, so the exception goes to whatever runs the network driver's receive callback. Cause pointer (one permalink): https://github.com/mirage/mirage-tcpip/blob/6147c0c80cfb5c16ac033e04bd2b8b7843a48cec/src/ipv6/ipv6.ml#L98-L100
- Who hits it and when: a unikernel with the IPv6 stack enabled, whenever such a packet arrives on its interface.
- Driver effect, FROM READING THE SOURCE ONLY (no unikernel or driver was run; say so): mirage-net-xen 2.1.9 runs the receive callback inside `Lwt.catch` and logs "Callback FAILED with exception" for it, so there it costs one error log line per such packet: https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L861-L873 . Other network drivers were not looked at.
- The six packet shapes (all observed in the harness log, run A, on main 6147c0c):
  1. IPv6 with next header 0 (hop-by-hop) and an empty payload
  2. hop-by-hop header whose length field runs past the end of the packet
  3. destination options header ending in a PadN option cut after its type byte
  4. router advertisement with an NDP option whose length byte is 0
  5. neighbor solicitation with an NDP option length past the end of the packet
  6. 4-byte ICMPv6 echo request, or 8-byte router advertisement
- Control: a valid echo request to the link-local address is still handled and its reply queued (T7 PASS).
- Expected: malformed packets are dropped (like other bad input), not raised out of `Ipv6.input`.
- How it was observed (for one sentence and the fold): a small dune harness compiles `ndpv6.ml`, `ipv6_wire.ml` and the checksum code from main as they are, builds each packet with a correct ICMPv6 checksum where it has one, and calls `Ndpv6.handle` on a fresh context; command `dune exec ./test_ndpv6.exe`. Harness files: `ndpv6-harness/` on the proof page. Nothing was run in a unikernel or on Xen.
- Decisive trace lines (harness log, run A, verbatim, for the one fold):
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
  The fold holds exactly these lines (revision, command, six FAIL lines, control PASS, total); put the six packet shapes as a plain list in the visible text without exception text.
- Workaround: none known in mirage-tcpip itself.
- Affected releases: main at 6147c0c (27 Nov 2026, still the head on 16 Dec 2026); older releases not checked.
- Fix: none proposed in this text. Do not mention a patch, a PR or any offer.
- Proof page (shared folder; the `ndpv6-*` files belong to this issue, the netif files to a separate mirage-net-xen report): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md
- Removed from the old body because unsupported: the claim that robur-coop/qubes-miragevpn pins mirage-net-xen 2.1.5 (its config.ml asks only for >= 2.1.3). Do not mention 2.1.5 or qubes-miragevpn.
- Last line, exactly: Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.
