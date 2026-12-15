A netfront that misbehaves (for example a client VM, when `Netif` runs as the backend as in qubes-mirage-firewall) can make the backend queue more RX requests than the ring has slots. Some other values a peer writes into the rings end `Netif.listen` with an exception, or raise into `Lwt.async_exception_hook`, instead of being logged and dropped.

I found these with a test harness that compiles the real mirage-net-xen 2.1.9 (`03d7ac1`) and shared-memory-ring 3.2.1 code, with the Xen layer (grant tables, event channels, xenstore) mocked, so the test writes ring contents the way a peer would. I haven't reproduced any of this in a running unikernel, and I haven't checked how qubes-mirage-firewall reacts when a client's `listen` fails.

| Written by | What | Result on 2.1.9 |
|---|---|---|
| frontend | moves rx `req_prod` forward again before the backend has responded | 512 requests queued in `rx_grants` on a 256-slot ring |
| frontend | rx `req_prod = 9999` | `listen` fails: `Ring.Rpc.Back.ack_requests: Netif.Backend.RX: impossible req_prod 9999 (req_cons 0, 256 slots)` (with mirage/shared-memory-ring#46; without it the backend spins, mirage/shared-memory-ring#45) |
| frontend | two-fragment TX request whose first fragment has a bad grant | one response missing (`req_prod=2 rsp_prod=1`); the TX ring stays one response behind afterwards |
| backend | TX response `NETIF_RSP_DROPPED` | `Failure("Netif: backend dropped our frame")` reaches `Lwt.async_exception_hook` |
| backend | TX response status 2 | `listen` fails: `Invalid TX.Response.status 2` |

The first row is the one I'd look at first. `post_receive` ([netif.ml#L581](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581)) and `backend_get_n_grefs` ([netif.ml#L181](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L181)) move every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring. `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`), so each new batch is accepted while the earlier ones are still unanswered. The harness stops after two batches; it did not run the backend out of memory. The bound I proposed in mirage/shared-memory-ring#46 also only checks `req_prod - req_cons`, so it doesn't cover this: the 512 is the same with and without #46.

The two backend rows come from `check_reply` failing on non-`OKAY` statuses ([netif.ml#L242-L244](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L242-L244)) with `write` re-raising in `Lwt.on_failure` ([netif.ml#L828](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L828)), and from `TX.Response.read` calling `failwith` on an unknown status ([tX.ml#L114](https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L114)) inside `Front.poll` in `listen`, which has no handler.

I'm opening this as an issue first and won't send a PR unless you'd like one. The harness, its full output and the patches I used to make all checks pass are here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a6436421ae6baa7648d140ff70ef8725ce5a610/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md. The patches bound `ack_requests` against `rsp_prod_pvt`, cap `rx_grants` at `nr_ents`, map an unknown TX status to `ERROR`, log non-`OKAY` TX responses instead of raising, catch around `post_receive` and `Front.poll`, and send a response for every fragment when assembly fails. They are probably not the shape you'd want, so treat them as notes.

<details><summary>Harness output: stock, with shared-memory-ring#46, with the patches</summary>

```
## A. stock mirage-net-xen 2.1.9 + stock shared-memory-ring 3.2.1
$ dune exec harness/test_f01.exe
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=512 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
Terminated
EXIT_CODE=143
(stopped by hand after about 5 minutes at 100% CPU in T4, the shared-memory-ring#45 loop)

## B. stock mirage-net-xen 2.1.9 + shared-memory-ring with PR #46 (7b0bbbc) applied
$ dune exec harness/test_f01.exe
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=512 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
[FAIL] T4_client_corrupt_rx_ring_listen_alive: listen_exn=Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.RX: impossible req_prod 9999 (req_cons 0, 256 slots)")
[FAIL] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=1 delivered=0
[FAIL] T6_regression_valid_multifrag_tx: req_prod=4 rsp_prod=3 payload="HELLO_WORLD_FRAG"
TOTAL_FAILURES=6
EXIT_CODE=1

## C. with the patches (instead of #46)
$ dune exec harness/test_f01.exe
[PASS] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=256 rejected_second_unresponded_batch=true
[PASS] T2_uplink_dropped_no_async_crash: async_exceptions=0 ()
[PASS] T3_uplink_unknown_status_listen_alive: listen_exn=None
[PASS] T4_client_corrupt_rx_ring_listen_alive: listen_exn=None
[PASS] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=2 delivered=0
[PASS] T6_regression_valid_multifrag_tx: req_prod=4 rsp_prod=4 payload="HELLO_WORLD_FRAG"
TOTAL_FAILURES=0
EXIT_CODE=0
$ dune runtest shared-memory-ring
Ran: 14 tests in: 0.99 seconds.
OK
```

T6 sends a valid two-fragment packet on the same ring right after T5. It is delivered; the missing response is the one T5 left behind.

</details>

Written with AI assistance.
