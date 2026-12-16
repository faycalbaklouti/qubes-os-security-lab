A netfront that misbehaves (for example a client qube, when `Netif` runs as the backend as in qubes-mirage-firewall) can make the backend queue more RX requests than the ring has slots. Some other values a peer writes into the rings end `Netif.listen` with an exception, or raise into `Lwt.async_exception_hook`. I'd expect such values to be logged and dropped; that is my expectation, not a documented contract.

The RX queue is the one I'd look at first. When the frontend moves rx `req_prod` forward again before the backend has responded, the backend accepts the second batch too and holds 512 requests in `rx_grants` on a 256-slot ring. `post_receive` ([netif.ml#L581](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581)) moves every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring. But `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`), so a new batch is accepted while the earlier ones are still unanswered. The bound in mirage/shared-memory-ring#46 also only checks `req_prod - req_cons`, so this is the same with and without it. The harness stops after two batches; I didn't run the backend out of memory.

The other results are smaller. From the frontend, rx `req_prod = 9999` ends `listen` with `impossible req_prod 9999 (req_cons 0, 256 slots)` once shared-memory-ring#46 is applied (without it the backend spins, mirage/shared-memory-ring#45), and a two-fragment TX request whose first fragment has a bad grant gets one response instead of two, so the TX ring stays one response behind afterwards. From the backend, a TX response of `NETIF_RSP_DROPPED` reaches `Lwt.async_exception_hook` as `Failure("Netif: backend dropped our frame")`, and a TX response with status 2 ends `listen` with `Invalid TX.Response.status 2`. For those two, `check_reply` fails on non-`OKAY` statuses and `write` re-raises in `Lwt.on_failure` ([netif.ml#L242-L244](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L242-L244)), and `TX.Response.read` calls `failwith` on an unknown status inside `Front.poll` in `listen`, which has no handler ([tX.ml#L114](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L114)).

I found these with a test harness that compiles the real mirage-net-xen 2.1.9 (`03d7ac1`, still the current HEAD) and shared-memory-ring 3.2.1 code with the Xen layer (grant tables, event channels, xenstore) mocked, so the test writes ring contents the way a peer would. Nothing here ran in a unikernel or on Xen, and I haven't checked how qubes-mirage-firewall reacts when a client's `listen` fails. The harness (`test_netif.ml`), its setup script (`netif-harness-setup.py`) and the exact commands (`netif-run.sh`) are in the proof folder; there is no one-command reproducer outside it: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md

Expected: values the peer gets wrong are logged and dropped, the backend never holds more RX requests than the ring has slots, and every TX request gets a response.

Actual: 512 requests queued on a 256-slot ring, two peer values end `listen`, one raises into `Lwt.async_exception_hook`, and one TX request gets no response.

I'm opening this as an issue first and will send a PR only if you want one. The patches that make all checks pass are in the proof folder (`mirage-net-xen-fix.patch`, `shared-memory-ring-fix.patch`). They bound `ack_requests` against `rsp_prod_pvt`, cap `rx_grants` at `nr_ents`, map an unknown TX status to `ERROR`, log non-`OKAY` TX responses instead of raising, catch around `post_receive` and `Front.poll`, and send a response for every fragment when assembly fails. They are probably not the shape you'd want, so treat them as notes.

<details><summary><strong>Harness output</strong></summary>

Each run is `dune exec harness/test_f01.exe`.

```
## A. stock mirage-net-xen 2.1.9 + stock shared-memory-ring 3.2.1
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=512 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
Terminated
EXIT_CODE=143
```

Run A was stopped by hand after about 5 minutes at 100% CPU in T4, the shared-memory-ring#45 loop.

```
## B. with shared-memory-ring#46
[FAIL] T4_client_corrupt_rx_ring_listen_alive: listen_exn=Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.RX: impossible req_prod 9999 (req_cons 0, 256 slots)")
[FAIL] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=1 delivered=0
## C. with the patches in the proof folder
[PASS] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=256 rejected_second_unresponded_batch=true
[PASS] T2_uplink_dropped_no_async_crash: async_exceptions=0 ()
[PASS] T3_uplink_unknown_status_listen_alive: listen_exn=None
[PASS] T4_client_corrupt_rx_ring_listen_alive: listen_exn=None
[PASS] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=2 delivered=0
TOTAL_FAILURES=0
```

</details>

Written with AI assistance: AI models found these by code reading, wrote and ran the harness, and wrote this text; nobody re-ran the harness by hand.
