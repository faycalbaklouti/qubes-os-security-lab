# EXP-U8-01: `mirage-net-xen` & `shared-memory-ring` peer ring/status exceptions and unresponded-request overflow crash Mirage firewall/DNS unikernels

A compromised `sys-net` or downstream Client AppVM can crash `qubes-mirage-firewall` or `qubes-mirage-dnshole` (terminating network access for every AppVM behind it) through four unguarded peer-controlled Xen netif ring paths in `mirage-net-xen` `2.1.9` (`03d7ac1065c3`) and `shared-memory-ring` `3.2.1` (`8278e6ea61c4`, including PR `#46`).

## Scope and Threat Model

| Field | Value |
|---|---|
| Components | `mirage/mirage-net-xen` `2.1.9` (`lib/netif.ml`, `lib/tX.ml`), `mirage/shared-memory-ring` `3.2.1` (`lib/ring.ml`) |
| Configuration | Opt-in (`qubes-mirage-firewall`, `qubes-mirage-dnshole`, `qubes-miragevpn`) |
| Attackers | Untrusted `sys-net` (Xen netback facing Mirage's netfront) or untrusted Client AppVM (Xen netfront facing Mirage's netback) |
| Boundary & Impact | Cross-qube DoS (`exit 2` via `!Lwt.async_exception_hook` or unikernel OOM abort), killing `sys-firewall` for all connected qubes |
| Evidence Tier | Compiled real `mirage-net-xen 2.1.9` + `shared-memory-ring` OCaml libraries in Dune Lwt ring harness (`6/6` fail pre-fix, `6/6` pass post-fix + `14/14` upstream `shared-memory-ring` unit tests) |

## Technical Root Causes

1. **Uplink (`sys-net`) `DROPPED`/`ERROR` TX response triggers `!Lwt.async_exception_hook` (`exit 2`) (`mirage-net-xen/lib/netif.ml:238-245, 826-829`):**
   `Netif.write` in `Front` mode returns `Ok ()` immediately without awaiting `released` and attaches `Lwt.on_failure released (function | Lwt_ring.Shutdown -> ... | ex -> raise ex)`. Whenever `sys-net` answers any transmitted frame with `NETIF_RSP_DROPPED` (`0xfffe`), `NETIF_RSP_ERROR` (`0xffff`), or `NETIF_RSP_NULL` (`1`), `Unified_TX_Ops.check_reply` fails `released` with `Failure`. Re-raising inside `Lwt.on_failure` invokes `!Lwt.async_exception_hook`, terminating the unikernel.

2. **Uplink (`sys-net`) unknown 16-bit TX response status kills `Netif.listen` (`mirage-net-xen/lib/tX.ml:110-115`, `lib/netif.ml:880-885`):**
   `TX.Response.read` calls `failwith` on any status value outside `{0, 1, 0xfffe, 0xffff}`, and `Lwt_ring.Front.poll` runs in `Netif.listen` without an exception handler. An unrecognized status word from `sys-net` aborts `Netif.listen` and exits `qubes-mirage-firewall`'s main `Lwt.choose` loop.

3. **Client AppVM `rx_ring` unresponded-request overflow (`shared-memory-ring/lib/ring.ml:285-299` + `mirage-net-xen/lib/netif.ml:181-185, 578-585, 878`):**
   Even with `shared-memory-ring#46` applied, `Ring.Rpc.Back.ack_requests` only checks `(req_prod - req_cons) <= nr_ents` instead of Xen's `RING_REQUEST_PROD_OVERFLOW` invariant `(req_prod - rsp_prod_pvt) <= nr_ents`. Because `Unified_RX_Ops.post_receive` consumes `rx_ring` slots into `rx_grants` (`Lwt_dllist`) on every event-channel wake-up while `rsp_prod_pvt` only advances when traffic is sent to that client, a client advancing `req_prod` by `<= nr_ents` per kick grows `rx_grants` without bound until the unikernel hits OOM. In addition, `post_receive` at `netif.ml:878` runs outside `rx_poll`'s `try/catch`, so any `Failure` raised by `ack_requests` escapes `Netif.listen` (crashing `qubes-mirage-dnshole`, or disconnecting the VIF).

4. **Multi-fragment bad-grant TX response slot leak (`mirage-net-xen/lib/netif.ml:520-541, 832-841, 862`):**
   When a multi-fragment TX frame fails `Import.copy_from` on an earlier fragment, `assemble_packet` aborts `Lwt_list.iter_s` immediately, leaving the remaining fragments and `extra_ids` without `TX.Response` entries on `tx_ring` (`req_cons > rsp_prod_pvt`).

## Maintainer-View Fix (Note `AGENTS.md` 7e: file issue first on Mirage repos)

- In `shared-memory-ring/lib/ring.ml`, bound `ack_requests` against `(req_prod - rsp_prod_pvt) land idx_mask <= nr_ents` (and `pending <= total_unresponded`), and bound `ack_responses` against `(req_prod_pvt - rsp_cons) land idx_mask`.
- In `mirage-net-xen/lib/tX.ml` and `lib/netif.ml`, map unknown `TX.Response` status values to `ERROR`, log non-`OKAY` TX completions in `check_reply` / `Lwt.on_failure` instead of raising into `async_exception_hook`, cap `rx_grants` at `nr_ents`, guard `post_receive` and `Front.poll` in `Netif.listen` just like `rx_poll`, and ensure `assemble_packet` + `Lwt.finalize` release every fragment and `extra_id` slot on error.

## Verification Output

### Pre-fix
```text
$ dune exec harness/test_f01.exe
[FAIL] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=512 rejected_second_unresponded_batch=false
[FAIL] T2_uplink_dropped_no_async_crash: async_exceptions=1 (Failure("Netif: backend dropped our frame"))
[FAIL] T3_uplink_unknown_status_listen_alive: listen_exn=Failure("Invalid TX.Response.status 2")
[FAIL] T4_client_corrupt_rx_ring_listen_alive: listen_exn=Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.RX: impossible req_prod 9999 (req_cons 0, 256 slots)")
[FAIL] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=1 delivered=0
[FAIL] T6_regression_valid_multifrag_tx: req_prod=4 rsp_prod=3 payload="HELLO_WORLD_FRAG"
TOTAL_FAILURES=6
EXIT_CODE=1
```

### Post-fix + upstream unit tests
```text
$ dune exec harness/test_f01.exe
[PASS] T1_ring_rsp_prod_overflow: nr_ents=256 consumed=256 rejected_second_unresponded_batch=true
[PASS] T2_uplink_dropped_no_async_crash: async_exceptions=0 ()
[PASS] T3_uplink_unknown_status_listen_alive: listen_exn=None
[PASS] T4_client_corrupt_rx_ring_listen_alive: listen_exn=None
[PASS] T5_multifrag_bad_gref_tx_rsp_sync: req_prod=2 rsp_prod=2 delivered=0
[PASS] T6_regression_valid_multifrag_tx: req_prod=4 rsp_prod=4 payload="HELLO_WORLD_FRAG"
TOTAL_FAILURES=0
EXIT_CODE=0

$ dune runtest shared-memory-ring io-page
.
Ran: 1 tests in: 0.01 seconds.
OK
{ req_prod=0 rsp_prod=0 req_event=1 rsp_event=1 rsp_prod_pvt=0 req_cons=0 }
{ req_prod=1 rsp_prod=0 req_event=1 rsp_event=1 rsp_prod_pvt=0 req_cons=0 }
{ req_prod=1 rsp_prod=1 req_event=2 rsp_event=1 rsp_prod_pvt=1 req_cons=1 }
.
Ran: 1 tests in: 0.00 seconds.
OK
..............
Ran: 14 tests in: 0.98 seconds.
OK
OCaml read(1024) write(1024): 1179.61 MiB/sec
C read(1024) write(1024): 658.96 MiB/sec
EXIT_CODE=0
```
