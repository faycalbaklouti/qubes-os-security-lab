A peer that writes an impossible producer index into a shared ring makes the consumer revisit slots until the unikernel runs out of memory. In qubes-mirage-firewall, a client qube can do this through the TX ring and the net qube through the RX ring. Either one crashes the firewall, and every other client qube loses its network.

`Back.ack_requests` and `Front.ack_responses` loop until the indices match. The other checks subtract the two indices without reducing them modulo 2^32.

The consumer now computes the distance to the shared producer index modulo 2^32, like RING_IDX in C. If the distance exceeds the ring size, the consumer raises `Failure` with the ring name and both indices before consuming any slot. Otherwise both loops consume exactly that many slots. Both checks for unconsumed entries and `Front.to_string` use the same distance. mirage-net-xen already catches the `Failure`. It logs "Failed to read the ring" and stops reading that ring, and the firewall keeps serving the other clients.

`lwt_test` now reports failures to `dune runtest`, which previously passed despite them.

`Int64.to_int 0xffff_ffffL` compiles with 31-bit ints. There the mask is -1, the distance stays signed, and negative values are rejected. Please check 32-bit OCaml. I couldn't build or run it there.

<details><summary><strong>Testing and verification</strong></summary>

I built qubes-mirage-firewall 1c582c8 against main and this branch. I ran each build on Qubes OS 4.3.2 as the firewall between a client qube and the net qube. On main, a hostile client writing req_prod=1 after three requests crashed the firewall, and the other client lost ping, DNS, UDP and HTTP. A hostile net qube writing rsp_prod=0xfffffff0 also crashed it. On this branch, the firewall logged `Failure` and kept running in both cases. After the client attack, the other client passed all four checks.

I also pushed 4294977400 requests through Front and Back in a program without Xen. Main fails at the 2^32 wrap, and the branch handles every request and response once and in order. That program does not check event notifications across the wrap. `dune runtest` passes at every commit, and the two new cases fail on main. I didn't fault-inject block rings. All logs and hashes are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/mirage__shared-memory-ring__46-v3/README.md.

</details>

<details><summary>Decisive lines</summary>

```
main, backend (firewall console):
Fatal error: allocation failure during minor GC
main, frontend (firewall console):
Fatal error: allocation failure during minor GC
branch, backend (firewall console):
[ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.Backend.TX: impossible producer index 1 (consumer 3, 256 slots)")
branch, frontend (firewall console):
[ERROR] [net-xen channel] [Frontend-RX] Failed to read the ring: Failure("Ring.Rpc: Netif.RX.0: impossible producer index 4294967280 (consumer 7, 256 slots)")
branch, other client after the backend attack:
[after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1028ms
[after_attack] dns_query: OK(ip=198.51.100.7)
[after_attack] udp_echo: OK(b'ECHO:good-udp')
[after_attack] http_get: OK('SMR_OK!')
wrap, main:
FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests (cpu 70.7s)
wrap, branch:
OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order (cpu 72.6s)
```

</details>

Fixes #45

Written with AI assistance: an AI model found the bug in a code audit, rewrote the patch, the tests and this text, and ran the unit, wraparound and live firewall tests on Qubes OS 4.3.2, with no step checked by hand.
