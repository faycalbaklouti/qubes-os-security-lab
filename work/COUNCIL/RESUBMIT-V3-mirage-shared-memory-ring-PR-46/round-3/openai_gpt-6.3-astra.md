BLOCKING:
- `lib/ring.ml:180,252`; `lwt_test/lwt_test.ml:95-115,122-123` | The notification change is independent of rejecting impossible producer indices. It also fails its own tests on 31-bit OCaml: `idx_mask` is `-1`, so with old index 0, new index 1 and event 2, the comparison remains `-1 < 1`, returning `true` where both tests expect `false`. | Delete both notification hunks, their tests and the corresponding commit-message claims. Keep the bounded consumers and their regression tests.

NON-BLOCKING:
- Smallest fix | Validate the distance from each consumer to its sampled producer against ring capacity before invoking any callback, then consume exactly that many slots. The diff goes further by changing notification decisions.
- State ownership | `Front.ack_responses` owns `rsp_cons` at `lib/ring.ml:195-203`; `Back.ack_requests` owns `req_cons` at `290-298`. `idx_sub` computes the distance at `134-135`; `pending` alone validates it at `141-146`. Readiness checks use that distance at `171,241`, diagnostics at `206`, and notification comparisons at `180,252`. Keep the readiness checks consistent with the bounded loops across wrap.
- Existing helpers and fixtures | Searched `lib/`, `lwt/`, `lib_test/` and `lwt_test/` for index arithmetic, capacity checks, producer accessors and ring fixtures. `of_buf_no_init` computes `nr_ents` at `lib/ring.ml:77-85`; `slot` masks a slot address at `123-127`, but cannot validate a count. `alloc_page` and `one_request_response` provide the existing fixture at `lwt_test/lwt_test.ml:23-30`. No existing RPC helper validates producer distance.
- Tests and runner | Neither rejection test merely exercises a guard. Both check full-ring consumption and rejection before the first callback. Keep `run_test_tt_main` at `lwt_test/lwt_test.ml:125` so failures reach Dune. The existing request-response assertions are unchanged. The recorded three-arm run shows both rejection tests fail on the base and revert, and pass on the reviewed head.
- Other observable changes | `lib/ring.ml:206` changes the diagnostic count after wrap. `lib/ring.mli:73-75,134-136` documents the new `Failure` behavior. No public signatures, ring defaults or callback ordering change.

CHOICE: n/a
VERDICT: shrink
