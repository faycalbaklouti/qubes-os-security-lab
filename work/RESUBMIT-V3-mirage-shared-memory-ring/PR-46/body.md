A peer that writes an impossible producer index into a shared ring can crash a Mirage unikernel. `Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` read the producer index from the shared page and consume slots until their own counter equals it. The peer controls that index. If it writes a value behind the consumer, or more than one ring ahead, the loop keeps going round the ring and the unikernel runs out of memory. In qubes-mirage-firewall a client qube can do this on its TX ring and the net qube on its RX ring. The firewall then crashes, and every other client qube loses its network.

With this change, the distance between a shared index and our own counter is taken modulo 2^32, like `RING_IDX` in C. If that distance is larger than the ring, both consumer loops raise `Failure` with the ring name and both indices before they consume any slot. Otherwise they consume exactly that many slots. The other checks that compare a shared index with ours use the same distance. Our own counters and the indices we write don't change. mirage-net-xen already catches the `Failure`. It logs "Failed to read the ring" and stops reading that ring, so the firewall keeps serving its other clients.

The first commit makes `dune runtest` fail when a test case fails. Before, `lwt_test` ignored the result of `run_test_tt`.

Please check `idx_mask` for platforms where `int` has 31 bits. There the distance stays signed and negative values are rejected, but I couldn't compile that case.

<details><summary><strong>Testing and verification</strong></summary>

I built qubes-mirage-firewall 1c582c8 once against main and once against this branch. I ran each build on Qubes OS 4.3.2 as the firewall between an innocent client qube and the net qube. With main, a hostile client that wrote `req_prod=1` after 3 requests crashed the firewall, and the innocent client lost ping, DNS, UDP and HTTP; a hostile net qube that wrote `rsp_prod=0xfffffff0` also crashed it. With this branch the firewall logged the `Failure` in both cases and kept running, and after the client attack the innocent client still passed all four checks. An in-process run of 4294977400 requests through Front and Back fails at the 2^32 wrap on main and passes on this branch; I didn't fault-inject block rings, and the full logs are at PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

```
main, backend:    Fatal error: allocation failure during minor GC
main, frontend:   Fatal error: allocation failure during minor GC
branch, backend:  [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.Backend.TX: impossible producer index 1 (consumer 3, 256 slots)")
branch, frontend: [ERROR] [net-xen channel] [Frontend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.RX.0: impossible producer index 4294967280 (consumer 7, 256 slots)")
branch, innocent client after the attack: [after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss; dns_query: OK; udp_echo: OK; http_get: OK('SMR_OK!')
wrap, main:   FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests
wrap, branch: OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order
```

</details>

Fixes #45

Written with AI assistance: an AI model found the bug in a code audit, rewrote the patch, the tests and this text, and ran the unit, wraparound and live firewall tests, with nothing checked by hand.
