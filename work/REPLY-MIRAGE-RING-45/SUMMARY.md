# REPLY-MIRAGE-RING-45: summary

A reply to palainp on mirage/shared-memory-ring#45 is written, cleared by the council and queued for a judge as `JUDGE-QUEUE/items/REPLY-MIRAGE-RING-45.json`. This lane posted nothing.

## What palainp asked
- 7733382373 (11:30:53Z) quoted our line "The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them." and asked whether the wrap matters if it never occurs in practice.
- 7736234122 (13:17:01Z, which arrived while this lane ran) answered it himself: comparing our 63-bit ints with the uint32 the other end writes can go wrong sooner than 2^32 packets, because the other end controls the value. He is right, and the reply says so first.

## What was checked
| Question | Answer | Evidence |
|---|---|---|
| Can a peer trigger the loop without a wrap? | Yes. One impossible `req_prod` from a client qube, or `rsp_prod` from the net qube, crashed qubes-mirage-firewall on `main`; with #46 the firewall logged an error and kept running. | Live, bare-metal Qubes OS 4.3.2, KSM off (proof 879db18, traces already in #46) |
| When does an honest peer wrap? | After 2^32 requests on one ring; the counters restart at 0 on every reconnect. That is 49.7 days at a steady 1,000 requests/s, 5.0 days at 10,000/s, or 14.3 h at a saturated 1 Gbit/s of 1500-byte packets. | Arithmetic |
| Is 2^31 a problem? | No. `Ring.Rpc` keeps its counters in OCaml ints (63-bit on 64-bit builds), and the load stub returns the unsigned 32-bit value; `main` passed 2^31 in the run below. Our issue text said otherwise. | Code and in-process run |
| What does `main` do at the wrap? | The backend keeps consuming slots after the queued requests: `while t.req_cons != req_prod` never meets the wrapped index again. | In-process run of the real `lib/ring.ml` at 8278e6ea (unit level, no Xen) |
| Does #46 handle the wrap? | Yes: all 4,294,977,400 requests and responses arrived once and in order, and every counter read 104 right after the crossing. | Same run at 7b0bbbc2 |
| Did the unit tests cover the wrap, as we wrote? | No. No test in the repository or in #46 takes `Ring.Rpc` across 2^32. The issue and the #46 body were wrong, and the reply says so. | Read `lwt_test`, `lib_test` and the #46 diff |

With an honest peer the wrap is rare but reachable: a busy ring that stays connected for days at high request rates gets there. There is no data on real ring lifetimes, so the reply gives the rates and predicts nothing about typical use. The part that matters is the index the other end writes, which needs no wrap.

## Files (aws lane dir `REPLY-MIRAGE-RING-45/`)
- `planned/comment.md`: the text to post, sha256 b8213697668d4231336cdedbf5edde02395edcff6d9d434cf12666b84901eb2d. style-check `--kind comment --repo mirage/shared-memory-ring`: 0 failures and 0 warnings, also with `--all-linguistics`.
- `PLAN.md` (options, maintainers' preference with evidence, the choice after round 1), `CONTEXT.md` (what the critics read), `NOTES.md` (lane notes, skills-loaded line).
- `evidence/`: `wraptest.ml`, `build.sh`, the full runs (`main.log`, `pr46.log`, with the host line, internal), the public copies without it, the 100,000-request sanity runs, `fold-commands.sh` and the verbatim re-run outputs that the fold shows.
- Council record: `COUNCIL/REPLY-MIRAGE-RING-45/round-1` (plan) to `round-5`, each with SUMMARY.md and RESPONSES.md; round 5, a confirmation round on the exact queued bytes, is clean with 0 blocking from all three critics. Attempts that produced no critique are kept as `round-2-incomplete-1430Z` and `round-3-incomplete-1507Z`. The first start of round 1, stopped when the second comment arrived, is kept on the lane host only (`round-1-aborted-1331Z`).

## Models used
- Analysis, test, plan and reply text: Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`; every assistant message of the lane session). The writer gate fell back from Fable 5.2.
- Council critics: GPT 6.3 Astra (rounds 1 to 5), Gemini 4 Neon (rounds 1 to 5), Gemini 4 Carbon (rounds 4 and 5; it timed out or returned nothing before).

## Follow-ups for the orchestrator (not done here)
1. Issue #45 body: correct in place the `Int32`/2^31 sentences, the "four regression tests" claim, and the `unsafe_read` reference under `Ring.Rpc.Back` (it belongs to the `Pipe` signature). Leave alone the sentence palainp quoted.
2. PR #46 body: "32-bit index wraparound is covered only by the unit tests (dune runtest, 3/3)" is wrong.
3. Tracker `proofs/mirage__shared-memory-ring__46/README.md`, "Not covered": "The unit tests cover that arithmetic" is wrong. `evidence/` could be published there; the reply's fold stands on its own meanwhile.
4. Council runs on this lane host lost every critic twice (sessions ended after one line, or timed out) while the load average was 30 to 46 on 32 vCPUs. Whoever owns `council.py` may want to look at CRITIC_SLOTS (48) against the host size.

## Nothing left running
This lane started no VMs or lab qubes, changed nothing in any dom0, and queued nothing on perf2bm or perf3bm. Its monitors have all finished, and the local scratch (build directories) was removed after the evidence was copied.
