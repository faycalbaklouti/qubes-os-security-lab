# RESUBMIT-V3-mirage-shared-memory-ring: SUMMARY

| PR | keep or rewrite | commits | diff before and after (vs main) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [mirage/shared-memory-ring#46](https://github.com/mirage/shared-memory-ring/pull/46) | rewrite (code by Gemini 4 Carbon replaced; same behaviour, smaller) | 3: `11f3774` test runner fix, `d45e674` fix, `d3dfeaf` tests; head `d3dfeaf00ffaa65daa27a633a674c002a3a4c79c`, tree `4bff1561946893a26355b72c462ebe8cc461e6b9` (after the round-4 removal; was `3329fc1e`) | before: 2 files, +83/-17 (lib/ring.ml +38/-16); after: 3 files, +64/-15 (lib/ring.ml +24/-5, ring.mli +6/-2, lwt_test +34/-8) | `dune runtest` exit 0 at every commit; new cases: head exit 0 (3/3), main lib exit 1, fix reverted exit 1; 2^32 wrap: main FAIL, branch OK; live firewall on bare-metal Qubes OS 4.3.2: main crashes on both rings, branch rejects both and keeps serving (same domain ID) | proof-for-publish/mirage__shared-memory-ring__46-v3/ (README.md by Claude Opus 5.5) | **held, not queued**: draft PR-46/queue-item.draft.json; reason below |

## Why #46 is held

Rounds 1 (plan), 2 (patch) and 3 (shape, tree `e86bb16c`) blocked, and their points were applied. The orchestrator granted round 4: a shape round on tree `3329fc1e`. It said shrink again, with two removals. The `Sys.int_size` branch went, since `Int64.to_int 0xffff_ffffL` is already -1 where int has 31 bits, and the fix commit's claim that the ring keeps working after 2^32 requests went too. Both were applied by removal only. The new tree is `4bff1561` (head `d3dfeaf`, shortstat unchanged, 1 line differs). `dune runtest` passes at each commit, and the three arms hold. As the resume note says, the item is held with that tree, and nothing was queued. Details and the decisions left to the orchestrator (a round-5 shape grant, proof binding for the new tree, the text fixes before the body) are in HOLD.md.

## Steps and models (from this lane's transcript and council records)

| Step | Model |
|---|---|
| Finding | unknown (attribution.json) |
| Earlier verification | Claude Opus 5.5 (L6-e2e-mirage, on 7b0bbbc2) |
| Earlier patch (replaced) | Gemini 4 Carbon (attribution.json, DEEP-ATTRIB) |
| Code, commits, tests, builds, unit, wrap and live runs, FACTS.md, proof README, notes | Claude Opus 5.5 (this lane; no refusal fallback answered) |
| PR body draft | Claude Opus 5.5 via prose_writer.py (WRITER-OUT model=claude-opus-5-5) |
| Council rounds 1-4 (plan, patch, shape, shape) | GPT 6.3 Astra |
| Round-4 removals, re-run tests, HOLD.md | Claude Opus 5.5 (this lane, resumed session) |
| Kind judgement `[bug:mid]` | Claude Opus 5.5, agreed by GPT 6.3 Astra round 1; DoS only |

## Notes

- Duplicate check: our own items for this repo are #45 (issue) and #46 (this PR); no other open PR. No reply is owed: #46 has no reviews or comments.
- 31-bit OCaml: the mask compiles there by construction, but it was never compiled or run on a 32-bit switch. The body says so.
- `raw/live/out/versions.txt` names `07d7f3fd` in its `new_sha` line: a stale label in the run script. The kernel hash in each run.txt (`857bd517`) is the build of `1b71ab7b`, as build-new.log shows, and the README says this.
- Proof folder: `.pcap` files in raw/live/out/back-*/ are binary. Check the tracker's LFS patterns when publishing.
- Tracker note (not in this PR): `push_*_and_check_notify` on main compares the old shared producer with the peer's event index using plain subtraction. After the shared index wraps, this can miss a notification. The shape round asked for this to be dropped from the PR.
- Tracker note (not in this PR): the backend doesn't check C's `RING_REQUEST_PROD_OVERFLOW` (mirage/mirage-net-xen#128).
- style-check WARNs: commit messages 0 WARN. Shape: `size` 37 non-test lines (ring.mli doc lines plus the per-call-site distance; no smaller change keeps both loops bounded and the readiness checks consistent); `old-tests` 8 lines removed from lwt_test.ml (the old argument parser, replaced by run_test_tt_main, which takes -verbose itself). Body: S6 on one writer sentence (left for the prose round) and on the one-sentence disclosure. Proof README: 12 W11 identifier-density warnings (a reference page that has to name commits, files and hashes).
- Cleanup: the four throwaway qubes and the kernel dirs on perf2bm were removed (`qvm-ls` shows no e2e-r46 qube). The build scratch on the lab host was removed, and no container is left.
