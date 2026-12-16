# Plan: mirage/shared-memory-ring#46 rewrite

## Problem

`Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` loop `while cons != prod`, with `prod` read from the shared page (unsigned 32-bit) and `cons` our own OCaml int. A peer that writes a producer index behind the consumer, or more than one ring ahead, makes the loop run without end; each call of the callback allocates and the unikernel dies (live: qubes-mirage-firewall crashed by a client qube and by its net qube). Separately, every comparison between a shared index and our counter breaks after an honest ring passes 2^32 requests, because our counter keeps counting and the shared one wraps (in-process test, our 15 Dec comment on #45).

## Owner note

1. Owner: the two consumer loops own "how many slots to consume"; the distance between a shared index and our counter is computed in `has_unconsumed_*`, `push_*_and_check_notify`, the loops and `Front.to_string`. All in `lib/ring.ml`, module `Rpc`.
2. Existing helpers: `slot` already reduces an index with `land (nr_ents - 1)`; `unsafe_save_uint32` stores the low 32 bits, so writes of our counters need no masking.
3. Siblings: `Xenstore_ring`/`Console_ring` use `int32` positions; not touched.
4. Places this patch will change: one new `idx_sub` function (distance modulo 2^32) and one new `pending` check next to `slot`; call sites in Front (`has_unconsumed_responses`, `push_requests_and_check_notify`, `ack_responses`, `to_string`) and Back (`has_unconsumed_requests`, `push_responses_and_check_notify`, `ack_requests`).

## Code options

A. Keep the PR's code: mask every index operation (14 `land idx_mask`), bound check and message copied into both loops, `0xffff_ffff` literal. +38/-16 in lib.
B. (Preferred) Take the distance modulo 2^32 only where a shared index meets our counter (`idx_sub`, 7 call sites), leave our counters free-running (writes are truncated by the store, and differences between our own counters are exact). One `pending` function returns the slot count to consume or raises `Failure` with the ring name and both indices; both loops become `for _ = 1 to pending ... do`. Mask built as `Int64.to_int 0xffff_ffffL` so it still compiles where `int` has 31 bits. Expect about +20/-10 in lib.
C. Follow C's `RING_REQUEST_PROD_OVERFLOW` in the backend (bound `req_prod - rsp_prod_pvt`). Stricter, but it changes behaviour beyond the issue and alone misses a producer moved behind the consumer when responses are outstanding. Rejected: scope (mirage-net-xen#128).

Trade-offs: B is smaller and puts the bound in one place; it changes `to_string` output after a wrap (our counters print unmasked, as on `main`). The `Int64` spelling of the mask is less obvious than a literal; it needs one comment line. A plain `0xffff_ffff` is what most OCaml code writes but fails to compile on 32-bit OCaml.

Maintainers' preference, evidence: hannesm's recent commits are small and keep the code building on all platforms the opam file allows (42c340d "opam: avoid riscv (doesn't work there)", b8b1127 "unavailable on s390x & ppc64", f06c554 "fix compilation"); the file's style is plain OCaml with short comments. palainp (member) agreed on #45 that the peer controls the index ("that can be trigger sooner than 2^32 packet as the other end controls the value"). No maintainer has reviewed #46.

## Tests

Two OUnit cases in `lwt_test/lwt_test.ml` (the only file with `Ring.Rpc` tests), one for Back, one for Front, sharing one small setup helper: consume 5 valid slots, then a producer 3 behind the consumer, then a fresh ring with a producer far ahead (written as `-16`, stored as 0xfffffff0); each impossible index must raise `Failure`. No unit test for the 2^32 wrap: it needs 2^32 iterations (about 95 s CPU) and the counters are not settable through the `.mli`; the wrap is checked by the in-process program from our #45 comment, re-run on the new tree.

## Commits

1. `Ring.Rpc: reject impossible producer indices from the peer` (lib/ring.ml only; body says what breaks and why the distance is modulo 2^32; `Fixes #45`).
2. `test: Ring.Rpc rejects impossible producer indices` (lwt_test only). Both tests hang on `main`, so they come after the fix. Each commit passes `dune runtest`.

## Proof

Rebuild qubes-mirage-firewall 1c582c8 against the new tree (same Docker/podman flow as the published proof, ring sources replaced in the duniverse), rerun the two live cases and the innocent-client check on perf2bm (bare metal, KSM off) with the published scripts; base kernel reused (main unchanged). Re-run the wrap program on main and the new tree.

## Text

PR body from prose_writer.py with FACTS.md; examples: the repository's recent maintainer PRs have empty bodies (#42-#44), so the examples are the three newest merged PR bodies with text in this repository or in mirage/mirage-net-xen, the user of this code. Visible part: what breaks, cause, fix. Testing fold with decisive lines only; proof link. Title: the commit subject plus `[bug:mid]`.

## Choice

Option B, revised after round 1 (RESPONSES.md): mask `if Sys.int_size > 32 then Int64.to_int 0xffff_ffffL else max_int`; tests: full ring accepted, producer behind the consumer and nr_ents + 1 rejected before any callback (callback raises), notification asked for only when the peer's event index is reached; tests in a second commit after the fix; proof rerun records the same domain ID before and after.
