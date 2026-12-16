# PR mirage/shared-memory-ring#46: decision

Decision: **rewrite** (code and commits), keep the behaviour, the two tests' cases and the title kind `[bug:mid]`.

## Why rewrite

1. Who wrote it. RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB transcript match) gives the patch of commit 7b0bbbc2 to Gemini 4 Carbon (session ses_d9f90a6aaffeDssMOxZSS3SIGh, 56 of 67 added lines). The brief says code a Gemini model wrote is written again in this lane. Every changed line on the new branch is written in this session by Claude Opus 5.5.
2. Shape. The PR masks every index operation with `land idx_mask` (14 places), including the increments of our own counters and the event writes. Only the places where an index the peer wrote meets one of ours need it: `unsafe_save_uint32` stores the low 32 bits (`data[i] = Int_val(x)` into a `uint32_t`), and differences between two of our own counters are exact in a 63-bit int. The two consumer loops each carry their own copy of the bound check and error message.
3. Portability. `0xffff_ffff` (and the test's `0xffff_fff0`) is not a valid `int` literal where `int` has 31 bits, so the PR would stop compiling on 32-bit OCaml. The package's `available:` field doesn't exclude 32-bit x86 or arm32. Not verified on a 32-bit compiler in this lane (no 32-bit switch available); the claim rests on the OCaml lexer's literal range and is in the plan for the critic.
4. Text. The body claims a "slot indexing bug" that doesn't exist (`slot` already masks with `nr_ents - 1`) and says the unit tests cover the 32-bit wrap, which our 15 Dec comment on #45 retracted. The commit message says "verified with OCaml tests".
5. Tests are in the fix commit; the 15 Dec rule wants them in their own commit. Both tests loop forever on `main` (the bug), so they go after the fix.

## What stays

- Behaviour: a producer index more than `nr_ents` slots ahead of the consumer raises `Failure` from `ack_requests` / `ack_responses`; ring index distances are taken modulo 2^32, so an honest ring keeps working after 2^32 requests.
- Tests: the same cases in `lwt_test/lwt_test.ml` (the only fixture with `Ring.Rpc` tests): consume a few valid slots, then a producer behind the consumer and a producer far ahead, for Back and Front.
- Kind `[bug:mid]`: denial of service only (the firewall unikernel crashes); under the Qubes threat model that is not `sec`. Same tag as issue #45 and its pending edit.

## Not in this PR (tracker notes)

- The backend doesn't check the C `RING_REQUEST_PROD_OVERFLOW` condition (`req_prod - rsp_prod_pvt > nr_ents`), so a frontend can make the backend read slots that still hold unanswered responses. That is mirage/mirage-net-xen#128 territory (already filed by us), not the unbounded loop.
- Block rings were not fault-injected.

## Branch and base

- PR head seen: 7b0bbbc2c1129284c507af2135be08cf0d712c35 on fix/ring-rpc-prod-cons-bounds, base main 8278e6ea61c49438831ec1a18793eb9fc3d81c67 (snapshot taken 2026-12-16T04:07:35Z, no reviews, no PR comments).
- Duplicate check: our own items for this repo are issue #45 and this PR (docs/submissions.md lines 39 and 246); the repository's PR list shows no other open PR. Pending queue item RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45 edits the issue body only.
