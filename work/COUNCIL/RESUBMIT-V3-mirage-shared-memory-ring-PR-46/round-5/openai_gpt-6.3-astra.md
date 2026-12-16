BLOCKING: none

NON-BLOCKING:
- Smallest fix | Validate the wrapped producer distance once per batch and consume exactly that many slots on both endpoints. The production diff does that and keeps the availability checks and diagnostic count consistent.
- State ownership | `Front.ack_responses` owns `rsp_cons` (`lib/ring.ml:195–203`); `Back.ack_requests` owns `req_cons` (`lib/ring.ml:290–298`). Both use `pending` at lines 141–146. `idx_sub` at lines 134–135 supplies the distance at lines 142, 171, 206 and 241. Only `pending` checks the capacity bound.
- Existing helpers | Searched `lib`, `lwt`, `lib_test` and `lwt_test` for index arithmetic, producer accessors, capacity and fixtures. `slot` at `lib/ring.ml:123–127` masks slot addresses, not counter distances. The tests reuse `alloc_page`, `Rpc.of_buf`, `Front.nr_ents` and `unsafe_save_uint32`. The producer offsets at `lib/ring.ml:57–59` are private.
- Deletions | None. Both cases at `lwt_test/lwt_test.ml:75–100` check observable callback counts and rejection before callback execution. Neither merely exercises a guard. Keep the negative-distance check for 31-bit integers.
- Other behaviour | `lib/ring.mli:73–75,134–136` documents the new `Failure`. Availability checks and `Front.to_string` now use wrapped distances. Notification operators, defaults and the existing request-response test are unchanged. `lwt_test/lwt_test.ml:102` delegates argument handling and failure status to OUnit, so failed cases no longer pass silently.
- Verification | All three reviewed files match tree `4bff1561946893a26355b72c462ebe8cc461e6b9`. Static review only; I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
