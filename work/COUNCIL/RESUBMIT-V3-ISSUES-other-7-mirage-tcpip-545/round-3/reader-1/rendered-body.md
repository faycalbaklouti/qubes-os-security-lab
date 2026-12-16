The IPv6 stack raises an exception on some malformed packets instead of dropping them. A Cstruct bounds check in `Ndpv6.handle` raises `Invalid_argument` on six kinds of truncated or malformed IPv6/ICMPv6 packets. `Ipv6.input` calls it without a handler (https://github.com/mirage/mirage-tcpip/blob/6147c0c80cfb5c16ac033e04bd2b8b7843a48cec/src/ipv6/ipv6.ml#L98-L100), so the exception reaches the caller of the network driver's receive callback. Any such packet reaching an IPv6-enabled unikernel's interface triggers this. The stack should drop them like other malformed input.

Failing cases:

- IPv6 with next header 0 (hop-by-hop) and an empty payload
- a hop-by-hop header whose declared length exceeds the remaining packet size
- a destination options header ending in a PadN option cut after its type byte
- a router advertisement with a zero-length NDP option
- a neighbor solicitation with an NDP option extending past the packet
- a 4-byte ICMPv6 echo request, or an 8-byte router advertisement

A dune harness compiles main's unchanged IPv6 and checksum code and calls `Ndpv6.handle` with a fresh context per packet. ICMPv6 checksums are valid where applicable. A valid echo request to the link-local address queues a reply. I didn't test in a unikernel or on Xen. From source alone, mirage-net-xen 2.1.9 runs the receive callback inside `Lwt.catch` and logs "Callback FAILED with exception" (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L861-L873), so each packet likely logs one error. I didn't check other drivers.

I checked main at 6147c0c, not older releases. The harness (`ndpv6-harness/`) and the full log are in the `ndpv6-*` files at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md.

[collapsed: Harness output on main]

Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.
