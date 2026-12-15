# REPLY-MIRAGE-RING-45: reply to palainp on mirage/shared-memory-ring#45

palainp wrote twice. At 11:30:53Z (7733382373) he quoted our line "The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them." and said that if the wrap never occurs in practice "we're safe", asking "Am I alone thinking that?". At 13:17:01Z (7736234122) he answered himself: the shared counters are `uint32`, ours are 63-bit OCaml ints, so comparing them against a value the other end writes "can be trigger sooner than 2^32 packet as the other end controls the value".
His second comment is right. The reply should confirm it with the live evidence, answer his first question with the real numbers, and correct two wrong statements of ours that bear on both comments, without arguing or pushing.

## Verified facts (evidence tier)
1. On 64-bit builds the library's own counters (`req_cons`, `rsp_cons`, `req_prod_pvt`, `rsp_prod_pvt`) are OCaml ints that `main` never masks; the stub reads the shared field as `Val_int(uint32_t)`. Nothing happens at 2^31; with an honest peer the first mismatch is the peer's 32-bit index wrapping at 2^32. The issue body's "signed Int32 ... 0x8000_0000" wording is wrong. (code; confirmed by the run in 3)
2. A peer doesn't need the wrap: one impossible `req_prod` (client qube) or `rsp_prod` (netvm) made qubes-mirage-firewall on `main` run out of memory and abort (an innocent client lost its network); #46 rejected the ring and the firewall stayed up. (live, bare-metal Qubes OS 4.3.2, KSM off, proof 879db18, traces in the #46 body)
3. In-process run of the real `lib/ring.ml` and stub (Front and Back on one page, cstruct 6.3.0, OCaml 4.14.1), 2^32 + 10,000 requests. `main` 8278e6ea passes 2^31, then `FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests` (shared `req_prod=104`, `req_cons=4294967401`). #46 7b0bbbc2: `OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order`. (unit level, no Xen)
4. No test in #46 or in the repository takes a `Ring.Rpc` ring across 2^32: #46's two new tests check that impossible indices are rejected; `lib_test`'s signed/unsigned tests cover the int32 xenstore/console rings. So "only the unit tests cover them" (the sentence he quoted), the PR body and the proof README are wrong on this. (read the code)
5. Counters restart at 0 on every ring connection. 2^32 requests: 49.7 days at a steady 1,000/s, 5.0 days at 10,000/s, 14.3 h at a saturated 1 Gbit/s of 1500-byte packets; 6.44 TB at one full-size packet per request. Each slot covers at most one 4 KiB grant page by the ring format; mirage-net-xen negotiates SG and GSO (`lib/features.ml`), which let a larger packet span several slots plus an extra-info slot. So bytes per request vary, and the reply gives request counts only. (arithmetic)

## Options
A. Confirm and correct, no new evidence: "Yes" plus the live result; one sentence with the wrap numbers and the 2^31 correction; one sentence that #46's tests don't cross 2^32. About 110 words. What `main` and #46 do at a real wrap then rests on reading code, and the correction leaves the wrap untested.
B. A, plus one sentence on the in-process 2^32 run and its result, and one fold with the test program, the build commands and both outputs (host line removed). About 150 visible words. Every claim is checkable on the page, and the wrong "unit tests cover it" is replaced by a checked fact.
C. Only "Yes, exactly" and a pointer to the live runs. Shortest, but leaves the sentence he quoted wrong and his first question without numbers.

## What the maintainers would prefer (evidence)
- palainp, Qubes forum 44428/101 (12 Dec): "no 'bird's-eye view' of the project", "a lot of code lines that are very focused on issues", quick pushes after a review. So: a considered reply, no new code, nothing that invites churn.
- qubes-description-quality D5.1 and T1: the answer first (here, to his newest comment), one reference, no recap; detail folded.
- reynir on reynir/qubes-mirage-ssh-agent#19 (Mirage ecosystem): "Could you provide a reference to documentation for this?" Claims have to be checkable (B over A and C).
- AGENTS.md rules 6, 7, 7a, 7e: don't inflate, don't argue, retract wrong claims visibly, never rewrite quoted text. So: agree plainly, correct both errors in the reply, leave the quoted sentence in the issue body alone.

## Choice (before council)
B. Outline:
- P1: "Yes" to his second comment, with the live result from #46 (client qube and netvm, one write, out of memory at once).
- P2: his first comment: with an honest peer the wrap needs 2^32 requests on one ring without a reconnect (the numbers), so it won't happen by accident; nothing at 2^31 on 64-bit builds, the issue text is wrong there.
- P3: the correction of the sentence he quoted, then the run and its result (one sentence each), program and output in the fold.
- Trailer: `Written with AI assistance (<steps and models>).`

Follow-ups outside this reply (for the orchestrator): in-place correction of the issue body's 2^31/Int32 and "four regression tests" sentences and its `unsafe_read` reference under `Ring.Rpc.Back` (not the quoted sentence), of the PR #46 body's "covered only by the unit tests", and of the proof README; publishing the wrap test in the tracker.

## Choice after council round 1
B, as both valid critics chose (GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out). Changes from round 1 (answers in `COUNCIL/REPLY-MIRAGE-RING-45/round-1/RESPONSES.md`): no prediction about typical use, only request counts at two rates; the 2^31 correction owned in its own sentence; the test claims in the issue retracted as a whole (the quoted sentence and the four-tests sentence); the run stated as separate, in one process, without Xen; "net qube"; the fold's commands stage every file and were rerun verbatim; past tense for corrections; trailer from the records.
