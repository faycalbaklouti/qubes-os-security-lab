# FACTS: mirage/mirage-net-xen#128

Kind and tag: bug, [bug:mid] (kept). No security claim; no security-grounds paragraph.

Title (unchanged): Netif backend can queue more RX requests than ring slots, and some peer ring values end listen [bug:mid]

What breaks: a netfront that misbehaves (for example a client qube, when `Netif` runs as the backend as in qubes-mirage-firewall) can make the backend queue more RX requests than the ring has slots. Some other values a peer writes into the rings end `Netif.listen` with an exception, or raise into `Lwt.async_exception_hook`, instead of being logged and dropped.

Who hits it: unikernels using `Netif` as a backend (qubes-mirage-firewall towards its client qubes) or as a frontend (towards the net qube), when the peer writes unexpected ring values.

Evidence tier (must be stated plainly): a test harness that compiles the real mirage-net-xen 2.1.9 (03d7ac1) and shared-memory-ring 3.2.1 code with the Xen layer (grant tables, event channels, xenstore) mocked, so the test writes ring contents the way a peer would. Not run in a unikernel or on Xen. I didn't check how qubes-mirage-firewall reacts when a client's `listen` fails.

Lead example (round 1: the RX queue goes first, the rest is summarised in two short sentences by who writes the value; no five-row table in the body):
RX queue: the frontend moves rx `req_prod` forward again before the backend has responded; the backend accepts the second batch too and holds 512 requests in `rx_grants` on a 256-slot ring.
Other results, for reference (all on the proof page):
| Written by | What | Result |
| frontend | moves rx `req_prod` forward again before the backend has responded | 512 requests queued in `rx_grants` on a 256-slot ring |
| frontend | rx `req_prod = 9999` | with shared-memory-ring#46: `listen` fails with `impossible req_prod 9999 (req_cons 0, 256 slots)`; without it the backend spins (shared-memory-ring#45) |
| frontend | two-fragment TX request whose first fragment has a bad grant | (observed in the run with #46, the stock run never got there) one response missing (`req_prod=2 rsp_prod=1`); the TX ring stays one response behind afterwards |
| backend | TX response `NETIF_RSP_DROPPED` | `Failure("Netif: backend dropped our frame")` reaches `Lwt.async_exception_hook` |
| backend | TX response status 2 | `listen` fails: `Invalid TX.Response.status 2` |

Expected: values the peer gets wrong are logged and dropped; the backend never holds more RX requests than the ring has slots; every TX request gets a response.

Cause of row 1 (the one to look at first): `post_receive` moves every new RX request into `rx_grants` on each wake-up, and the comment there says the list is bounded by the ring. But `ack_requests` only checks `req_prod - req_cons`, not `req_prod - rsp_prod_pvt` (Xen's `RING_REQUEST_PROD_OVERFLOW`), so a new batch is accepted while the earlier ones are still unanswered. The bound in shared-memory-ring#46 also only checks `req_prod - req_cons`, so row 1 is the same with and without #46. The harness stops after two batches; it did not run the backend out of memory.
Cause permalink row 1: https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L581
Other pointers (one line, optional): backend rows: `check_reply` fails on non-`OKAY` statuses and `write` re-raises in `Lwt.on_failure` (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/netif.ml#L242-L244); `TX.Response.read` calls `failwith` on an unknown status inside `Front.poll` in `listen`, which has no handler (https://github.com/mirage/mirage-net-xen/blob/03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c/lib/tX.ml#L114).

Steps: the harness (`test_netif.ml`), its setup script (`netif-harness-setup.py`) and the exact commands (`netif-run.sh`, which runs `dune exec harness/test_f01.exe`) are in the proof folder. No one-command reproducer outside it.

Decisive lines (for the one fold; three labelled configurations, verbatim from netif-harness.log; command for each: `dune exec harness/test_f01.exe`; T6 in run B only inherits T5's missing response):
```
## A. stock mirage-net-xen 2.1.9 + stock shared-memory-ring 3.2.1
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=512 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
Terminated
EXIT_CODE=143
(note outside the code block: stopped by hand after about 5 minutes at 100% CPU in T4, the shared-memory-ring#45 loop)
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

Wording: 'logged and dropped' is what I expected, not a documented contract; say so as an expectation.
Patches: in the proof folder (`mirage-net-xen-fix.patch`, `shared-memory-ring-fix.patch`): bound `ack_requests` against `rsp_prod_pvt`, cap `rx_grants` at `nr_ents`, map an unknown TX status to `ERROR`, log non-`OKAY` TX responses instead of raising, catch around `post_receive` and `Front.poll`, and send a response for every fragment when assembly fails. Probably not the shape the maintainers want; notes only.
PR: none, on purpose: issue first, as palainp asked for the Mirage projects; I'll send a PR only if a maintainer wants one.
Workaround: none.
Affected: mirage-net-xen main 03d7ac1 (v2.1.9), still the current HEAD.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md

Disclosure facts: AI models found these by code reading, wrote and ran the harness, and wrote the text; nobody re-ran the harness by hand.
