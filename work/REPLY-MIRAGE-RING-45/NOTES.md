# REPLY-MIRAGE-RING-45 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T13:26Z
guide read: none exists for mirage/shared-memory-ring (`qubes-code-quality/references/repos/` covers QubesOS repositories only); the skills' general rules apply. 2026-12-15T13:26Z
writer: Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`); the writer gate fell back from Fable 5.2 (family.note on the lane host).
resume: the two earlier attempts left nothing on aws (attempt 1 crashed with EMFILE, attempt 2 ended with exit 143 after model retries); this run started fresh at 13:13Z.

## Thread state
- Anonymous API read at about 13:17Z: #45 open, one comment (palainp, 7733382373, 2026-12-15T11:30:53Z). PR #46 open, head 7b0bbbc2, mergeable, 0 comments, 0 reviews.
- 13:32Z: `HANDOFF-PALAINP-1317Z.md` (from the orchestrator) in the aws lane dir reported a second palainp comment, 7736234122 at 13:17:01Z. Re-read at 13:33Z: #45 has exactly these two comments, the body is unchanged, #46 still has 0 comments and 0 reviews. His second comment is right: the other end controls the shared index, so the loop doesn't need 2^32 requests. The reply answers it first.
- JUDGE-QUEUE had no item, done or held record for shared-memory-ring before this lane. mirage/mirage-net-xen#128 (ours) cross-references #45; not touched.

## Findings
1. On 64-bit builds the library's own counters are OCaml ints that `main` never masks, and `caml_cstruct_unsafe_load_uint32` returns `Val_int(uint32_t)`, so 0..2^32-1. Nothing happens at 2^31. The first mismatch is the peer's 32-bit index wrapping at 2^32. Our issue body's "signed Int32 ... 0x8000_0000" wording is wrong.
2. At the wrap, `main` loops: `while t.req_cons != req_prod` never meets the wrapped `req_prod` again. Confirmed by the in-process run below (unit level, no Xen).
3. #46 handles the wrap (same run).
4. No test in #46 or in the repository takes a `Ring.Rpc` ring across 2^32. The issue ("only the unit tests cover them"), the PR body ("covered only by the unit tests") and the proof README ("The unit tests cover that arithmetic") are wrong on this.
5. The fast case doesn't need the wrap: a single impossible `req_prod`/`rsp_prod` write crashed the firewall on `main` in the live run (bare-metal Qubes OS 4.3.2, proof 879db18); #46 rejects it.
6. 32-bit OCaml targets are not relevant: qubes-mirage-firewall builds for x86_64 (Solo5 Xen PVH). Not mentioned in the reply.

## Evidence (unit level: real lib/ring.ml and lib/barrier_stubs.c at each commit, cstruct v6.3.0, system ocamlopt 4.14.1, both ring ends in one process, no Xen)
- `evidence/wraptest.ml`, `evidence/build.sh`: the test and its build script.
- `evidence/main.log`, `evidence/pr46.log`: the full runs (2^32 + 10,000 requests), with the host line (internal only).
- `evidence/main.public.log`, `evidence/pr46.public.log`: the same without the host line, for the public fold.
- `evidence/*-100000.log`: sanity runs (100,000 requests) on both commits, both OK.
- Ran on the lane host aws4 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330), 13:24:38Z, cpu 76.3 s (main) and 78.5 s (#46).
- main 8278e6ea: `FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests`; shared `req_prod = 104`, backend `req_cons=4294967401`.
- #46 7b0bbbc2: `OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order`; all counters 104 right after the crossing.

## Numbers (2^32 = 4,294,967,296 requests on one ring; counters restart at 0 on every ring connection)
| steady rate | time to 2^32 |
|---|---|
| 100 requests/s | 497 days |
| 1,000 requests/s | 49.7 days |
| 10,000 requests/s | 5.0 days |
| 83,333 requests/s (1 Gbit/s of 1500-byte packets) | 14.3 h |
At one full-size (1500-byte) packet per request: 6.44 TB. mirage-net-xen negotiates SG and GSO (`lib/features.ml`), so one request carries at most one 4 KiB page; a 1500-byte packet takes one or two requests.

## Council
- Round 1 (plan) was first started at 13:31Z on the plan written before the second comment and stopped at 13:33Z before any critic finished; kept on the lane host as `round-1-aborted-1331Z` (prompt and inputs only). Restarted at 13:34Z on the updated plan: GPT 6.3 Astra ok (1 blocking), Gemini 4 Neon ok (4 blocking), Gemini 4 Carbon timed out at 900 s. RESULT: blocking; every point answered in `round-1/RESPONSES.md`; choice B kept, as both valid critics chose.
- Round 2 (reply): the first attempt (13:59Z to 14:30Z) lost all three critics (sessions ended after one line or with no text) and is kept as `round-2-incomplete-1430Z`. Rerun: Astra 0 blocking, Neon 2 blocking (the second-client result was claimed for both live runs; "rejects that ring" overstated teardown), Carbon timed out. Answered and revised.
- Round 3 (reply): the first attempt (14:51Z to 15:07Z) lost all three critics again (`round-3-incomplete-1507Z`). Rerun: clean (Astra, Neon); three wording points accepted (the double negative, "read past the 200 queued requests", "nothing happens at 2^31").
- Round 4 (reply): clean, and Carbon completed its first critique. Two non-blocking changes followed: the 201st-call sentence says the test stopped the loop, and the trailer names Carbon.
- Round 5 (confirmation on the final bytes, sha256 b8213697...): clean, 0 blocking from all three critics, no changes requested. It went past the skill's four-round guideline because the trailer had to change after round 4 and the posted text must be exactly what a clean round judged; recorded in `round-4/RESPONSES.md`.
- Host note: load average 30-46 on 32 vCPUs during the lost attempts; 214 of 1024 inotify instances in use at 14:33Z.

## Fold check
- The fold's command block (`evidence/fold-commands.sh`) was re-run verbatim in empty directories, for #46 with only the `sha=` value changed: same failing round and counters on main (exit 1), same in-order completion on #46 (exit 0); cpu 92.1 s and 94.4 s. The fold shows that re-run's output (`evidence/rerun-*.out.txt`).
- style-check `--kind comment --repo mirage/shared-memory-ring`: 0 failures, 0 warnings, also with `--all-linguistics` (after fixing one ambiguous "This" and one light verb).

## Follow-ups (not done by this lane; for the orchestrator)
- Issue #45 body also names `unsafe_read` under `Ring.Rpc.Back`; it belongs to the `Pipe` signature (`lib/ring.mli`).
- Issue #45 body: correct the 2^31/Int32 sentences and the "four regression tests" claim in place, without touching the sentence palainp quoted.
- PR #46 body: "32-bit index wraparound is covered only by the unit tests (dune runtest, 3/3)" is wrong.
- Tracker proof README `proofs/mirage__shared-memory-ring__46/README.md`, "Not covered": "The unit tests cover that arithmetic" is wrong; the new run could be published there (evidence/ here).
