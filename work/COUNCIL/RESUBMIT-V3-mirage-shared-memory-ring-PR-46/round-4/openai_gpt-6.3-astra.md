BLOCKING:
- `lib/ring.ml:134` | The `Sys.int_size` branch is redundant. `Int64.to_int` already discards the upper 33 bits on 32-bit platforms, so converting `0xffff_ffffL` gives `-1` there. ([ocaml.org](https://ocaml.org/manual/5.4/api/Stdlib.Int64.html?utm_source=openai)) | Keep `let idx_mask = Int64.to_int 0xffff_ffffL` and the signed lower-bound check at line 143.
- Commit `cff6e18`, final sentence before `Fixes #45` | The claim that the ring keeps working after 2^32 requests exceeds the fix. The notification comparisons at `lib/ring.ml:180,252` still use ordinary subtraction across wraparound. | Delete that sentence. Keep the explanation of modular consumer distances.

NON-BLOCKING:
- Smallest fix | Bound each consumer loop by the validated modular distance from its consumer to the sampled producer. The diff also corrects readiness checks, diagnostic output and test failure reporting.
- State ownership | `Front.ack_responses` owns `rsp_cons` at `lib/ring.ml:195-203`; `Back.ack_requests` owns `req_cons` at `290-298`. `idx_sub` computes the distance at `135`; `pending` validates it at `141-146`. Readiness uses it at `171,241`, diagnostics at `206`, and both loops at `197,292`. Keep the shared calculation.
- Existing helpers | Searched `lib`, `lib_test`, `lwt`, `lwt_test` and `examples` for producer accessors, index arithmetic, capacity and fixtures. The patch reuses `sring_rsp_prod`, `sring_req_prod`, `nr_ents`, `alloc_page`, `of_buf` and `unsafe_save_uint32`. The slot mask at `lib/ring.ml:125` computes a physical offset, not a producer distance. The header offsets at `57,59` are private.
- Tests | Keep both cases at `lwt_test/lwt_test.ml:75-100`. They check full-ring callback counts and rejection before the first callback in both directions. Neither merely exercises a guard. They do not establish counter wraparound.
- Public behaviour | `lib/ring.mli:73-75,134-136` documents the new `Failure`. The readiness checks and frontend diagnostic now use modular subtraction. Capacity, callback order, notification operators and defaults are unchanged. `lwt_test/lwt_test.ml:95-102` preserves the existing case and delegates argument parsing and failure status to OUnit. Keep the runner change.

CHOICE: n/a

VERDICT: shrink
