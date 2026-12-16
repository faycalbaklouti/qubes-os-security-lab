In a test harness, a misbehaving netfront made the `Netif` backend hold 512 RX requests on a 256-slot ring. The harness compiles mirage-net-xen 2.1.9 (`03d7ac1`, current HEAD) and shared-memory-ring 3.2.1. It mocks grant tables, event channels and xenstore, so the test writes ring contents the way a peer would. I didn't test on Xen or in a unikernel, or check how qubes-mirage-firewall handles a client's `listen` failure.

 If the frontend advances RX `req_prod` again before the backend responds, the backend accepts both batches. `post_receive` ([netif.ml#L581](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581)) moves every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring. But `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`). mirage/shared-memory-ring#46 has the same gap: 512 requests with or without it. The harness stops after two batches, so it didn't run the backend out of memory.

I'd expect invalid peer values to be dropped, but some end `Netif.listen` with an exception. From the frontend, rx `req_prod = 9999` ends `listen` once shared-memory-ring#46 is applied (without it the backend spins, mirage/shared-memory-ring#45). A bad grant on the first of two TX fragments gets one response instead of two, leaving the TX ring one response behind. From the backend, a TX response with status 2 ends `listen`, and `NETIF_RSP_DROPPED` reaches `Lwt.async_exception_hook`.

I'm opening this as an issue first and will send a PR only if you want one. The patches pass all checks and are for discussion. The proof page has the patches, harness, setup and exact commands: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md

[collapsed: Harness output, three configurations]

Written with AI assistance: AI models found these by code reading, wrote and ran the harness, and wrote this text, and nobody re-ran the harness by hand.
