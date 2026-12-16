In a test harness, a misbehaving netfront made the `Netif` backend hold 512 RX requests on a 256-slot ring. The harness compiles mirage-net-xen 2.1.9 (`03d7ac1`, current HEAD) and shared-memory-ring 3.2.1. It mocks grant tables, event channels and xenstore and writes the ring as a peer would. I didn't test on Xen or in a unikernel, or check how qubes-mirage-firewall handles a client's `listen` failure.

If the frontend advances RX `req_prod` again before the backend responds, the backend accepts both batches. `post_receive` ([netif.ml#L581](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581)) moves all new RX requests into `rx_grants` on each wake-up. The comment says the ring bounds the list. But `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`). mirage/shared-memory-ring#46 has the same gap: 512 requests with or without it. The harness stopped after two batches without exhausting backend memory.

I'd expect invalid peer values to be dropped, but some end `Netif.listen` with an exception. From the frontend, rx `req_prod = 9999` ends `listen` once shared-memory-ring#46 is applied (without it the backend spins, mirage/shared-memory-ring#45). A bad grant on the first of two TX fragments leaves the TX ring one response short. From the backend, a TX response with status 2 ends `listen`, and `NETIF_RSP_DROPPED` reaches `Lwt.async_exception_hook`.

I'll send a PR only if you want one. The patches are for discussion and pass all checks. They bound `ack_requests` by the unanswered requests and cap `rx_grants` at the ring size. They log unexpected TX statuses instead of raising and respond to every fragment when assembly fails. Patches, harness, setup and exact commands: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41496d654fc5c0b4c01e80d49f2f5bc85ae57d26/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md

<details><summary>Harness output, three configurations</summary>

Command: `dune exec harness/test_f01.exe`. Run A was stopped by hand after about 5 minutes at 100% CPU in T4, the shared-memory-ring#45 loop, so T4 and T5 come from run B.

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
