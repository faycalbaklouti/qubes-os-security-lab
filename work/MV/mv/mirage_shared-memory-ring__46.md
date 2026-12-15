# mirage/shared-memory-ring#46 (bound prod - cons, 32-bit index arithmetic) — maintainer-view pre-review

Base read: `main@8278e6ea`, `lib/ring.ml` (Rpc Front/Back), `lib/barrier_stubs.c`
(`caml_cstruct_unsafe_load_uint32` returns `Val_int(uint32_t)`, i.e. 0..2^32-1 on 64-bit; `save` truncates).
Linux reference: netback "Impossible number of requests" (`xenvif_fatal_tx_err`), netfront
"Illegal number of responses". PR head `7b0bbbc2` (1 commit). No review or comment yet.

## Verdict: keep as is (one optional tidy, only if a maintainer asks)

## Reasoning

- Right layer, and it is the "fix once at the shared entry point" shape: `Ring.Rpc.Front/Back` is used by
  mirage-net-xen (netfront and netback) and mirage-block-xen, so one fix covers all ring consumers instead of
  a check in each driver.
- Both parts are needed and coupled. Peer indices are read as unsigned 32-bit, while local counters are
  unbounded OCaml ints, so on `main` the `while cons != prod` loops never terminate once the ring wraps at 2^32
  messages (by reading the code this should be reachable on a long-lived busy netif; it was only shown in
  unit tests, not live), and a hostile peer can trigger the same loop immediately. The
  bound check is only correct once differences are taken modulo 2^32.
- Behaviour on an impossible index (raise `Failure`, caller drops that ring) matches what Linux netback/netfront
  do (treat the ring as broken). Shown end to end for netif front and back; block rings not fault-injected,
  stated in the body.
- Tests are small, use the existing ounit suite, and each test checks one case.

Optional tidy (do not push for this alone): the PR writes `( ... ) land idx_mask` in about 12 places. A
maintainer might prefer one helper, which also documents the RING_IDX semantics once, e.g.

```ocaml
  (* RING_IDX arithmetic: indices are 32-bit counters that wrap *)
  let idx_mask = 0xffff_ffff
  let idx_diff a b = (a - b) land idx_mask
```

and `idx_diff prod cons` at the call sites. Increments do not strictly need masking (the store truncates and
only differences are compared), so a smaller diff that masks only differences is possible; the PR's choice of
masking both mirrors C `RING_IDX` and is easier to reason about. The two identical
"pending > nr_ents -> failwith" blocks could share a helper too. All of this is style; offer it only if asked.

## Questions for the maintainer (only if they engage)

1. Would you prefer an `idx_diff` helper over the inline `land idx_mask` expressions?
2. Is raising `Failure` the error convention you want here, or would you rather have a dedicated exception
   (or a result) that drivers can match on?
