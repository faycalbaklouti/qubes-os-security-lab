A peer that writes an impossible producer index into a shared ring makes the consumer revisit slots until the unikernel runs out of memory. The peer controls that index, so no wrap is needed. In qubes-mirage-firewall, a client qube can do this through the TX ring and the net qube through the RX ring. Either one crashes the firewall, and every other client qube loses its network.

The cause is in `Back.ack_requests` and `Front.ack_responses`, which loop while `cons != prod`. The other checks subtract the two indices without reducing them modulo 2^32.

This PR takes the distance from our consumer to the shared producer index modulo 2^32, like RING_IDX in C. If that distance is larger than the ring, the consumer raises `Failure` with the ring name and both indices, before it consumes any slot. Otherwise both loops consume exactly that many slots. `has_unconsumed_requests`, `has_unconsumed_responses` and `Front.to_string` use the same distance. Our own counters and the event writes are unchanged. mirage-net-xen already catches the `Failure`. It logs "Failed to read the ring" and stops reading that ring, and the firewall keeps serving the other clients.

The first commit makes lwt_test fail when a test case fails. Until now, `dune runtest` passed even with failing cases. The last commit adds tests for Back and Front.

The mask is `Int64.to_int 0xffff_ffffL` so that it still compiles where int has 31 bits. On such a platform the mask is -1, the distance stays signed, and negative values are rejected. I couldn't compile or run this on 32-bit OCaml, so please check that case.

Fixes #45.

<details><summary><strong>Testing and verification</strong></summary>

I built qubes-mirage-firewall 1c582c8 once against main and once against this branch. I ran each build on Qubes OS 4.3.2 as the firewall between a client qube and the net qube. On main, a hostile client writing req_prod=1 after three requests crashed the firewall, and the other client lost ping, DNS, UDP and HTTP. A hostile net qube writing rsp_prod=0xfffffff0 also crashed it. With this branch, the firewall logged the `Failure` and kept running in both cases, and after the client attack the other client still passed all four checks.

I also pushed 4294977400 requests through Front and Back in a program without Xen. Main fails at the 2^32 wrap, and the branch handles every request and response once and in order. That program does not check event notifications across the wrap. `dune runtest` passes at every commit, and the two new cases fail on main. I didn't fault-inject block rings. All logs and hashes are at PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

```
main, backend:   Fatal error: allocation failure during minor GC
main, frontend:  Fatal error: allocation failure during minor GC
branch, backend: [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.Backend.TX: impossible producer index 1 (consumer 3, 256 slots)")
branch, frontend: [ERROR] [net-xen channel] [Frontend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.RX.0: impossible producer index 4294967280 (consumer 7, 256 slots)")
branch, other client after the attack: [after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss; dns_query: OK; udp_echo: OK; http_get: OK('SMR_OK!')
wrap, main:   FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests
wrap, branch: OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order
```

</details>
