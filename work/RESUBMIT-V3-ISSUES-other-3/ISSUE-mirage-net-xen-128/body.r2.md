In a test harness, a netfront that misbehaves made the `Netif` backend hold 512 RX requests on a 256-slot ring. The harness compiles the real mirage-net-xen 2.1.9 code (`03d7ac1`, still the current HEAD) and shared-memory-ring 3.2.1. It mocks grant tables, event channels and xenstore, so the test writes ring contents the way a peer would. Nothing here ran in a unikernel or on Xen, and I haven't checked how qubes-mirage-firewall reacts when a client's `listen` fails.

The RX queue is the one I'd look at first. When the frontend moves rx `req_prod` forward again before the backend has responded, the backend accepts the second batch too. `post_receive` ([netif.ml#L581](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581)) moves every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring. But `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`), so a new batch is accepted while the earlier ones are still unanswered. The bound in mirage/shared-memory-ring#46 has the same gap, so the count is 512 with and without it. The harness stops after two batches, so it didn't run the backend out of memory.

Some other values a peer writes end `Netif.listen` with an exception instead of being dropped, as I'd expect. From the frontend, rx `req_prod = 9999` ends `listen` once shared-memory-ring#46 is applied (without it the backend spins, mirage/shared-memory-ring#45). A two-fragment TX request whose first fragment has a bad grant gets one response instead of two, so the TX ring stays one response behind. From the backend, a TX response with status 2 ends `listen`, and `NETIF_RSP_DROPPED` reaches `Lwt.async_exception_hook`.

I'm opening this as an issue first and will send a PR only if you want one. The patches that make all checks pass are notes for discussion, probably not the shape you'd want. They and the harness, its setup and the exact commands are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md

<details><summary>Harness output, three configurations</summary>

Each run is `dune exec harness/test_f01.exe`. Run A was stopped by hand after about 5 minutes at 100% CPU in T4, the shared-memory-ring#45 loop, so T4 and T5 come from run B.

```
## A. stock mirage-net-xen 2.1.9 + stock shared-memory-ring 3.2.1
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=512 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
Terminated
EXIT_CODE=143
## B. with shared-memory-ring#46
[FAIL] T4_client_corrupt_rx_ring_listen_alive: listen_exn=Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.RX: impossible req_prod 9999 (req_cons 0, 256 slots)")
[FAIL] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=1 delivered=0
## C. with the patches on the proof page
[PASS] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=256 rejected_second_unresponded_batch=true
[PASS] T2_uplink_dropped_no_async_crash: async_exceptions=0 ()
[PASS] T3_uplink_unknown_status_listen_alive: listen_exn=None
[PASS] T4_client_corrupt_rx_ring_listen_alive: listen_exn=None
[PASS] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=2 delivered=0
TOTAL_FAILURES=0
```

</details>

Written with AI assistance: AI models found these by code reading, wrote and ran the harness, and wrote this text, and nobody re-ran the harness by hand.
