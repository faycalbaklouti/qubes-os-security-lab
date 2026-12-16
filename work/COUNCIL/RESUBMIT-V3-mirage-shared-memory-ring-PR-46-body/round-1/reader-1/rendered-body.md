A peer that writes an impossible producer index into a shared ring makes the consumer revisit slots until the unikernel runs out of memory. No wrap is needed. In qubes-mirage-firewall, a client qube can do this through the TX ring and the net qube through the RX ring. Either one crashes the firewall, and every other client qube loses its network.

`Back.ack_requests` and `Front.ack_responses` loop until the indices match. The other checks subtract the two indices without reducing them modulo 2^32.

The consumer now computes the distance to the shared producer index modulo 2^32, like RING_IDX in C. If the distance exceeds the ring size, the consumer raises `Failure` with the ring name and both indices before consuming any slot. Otherwise both loops consume exactly that many slots. Both checks for unconsumed entries and `Front.to_string` use the same distance.  mirage-net-xen already catches the `Failure`. It logs "Failed to read the ring" and stops reading that ring, and the firewall keeps serving the other clients.

`lwt_test` now reports failures to `dune runtest`, which previously passed despite them. New tests cover Back and Front.

`Int64.to_int 0xffff_ffffL` compiles with 31-bit ints. There the mask is -1, the distance stays signed, and negative values are rejected. Please check 32-bit OCaml. I couldn't build or run it there.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #45

Written with AI assistance: an AI model found the bug in a code audit, rewrote the patch, the tests and this text, and ran the unit, wraparound and live firewall tests on Qubes OS 4.3.2, with no step checked by hand.
