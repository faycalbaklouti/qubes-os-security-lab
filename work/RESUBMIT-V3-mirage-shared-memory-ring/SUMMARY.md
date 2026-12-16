# RESUBMIT-V3-mirage-shared-memory-ring: retest of palainp's #47 (16 Dec 2026, ~08:36-09:10 UTC)

palainp opened [mirage/shared-memory-ring#47](https://github.com/mirage/shared-memory-ring/pull/47) to fix #45 and supersede #46, and asked us to try it. Our #46 revision stays held by the orchestrator (item RESUBMIT-V3-mirage-shared-memory-ring-PR-46 unchanged).

| Case (on #47 head `f1f4c823`) | main | #47 | log |
|---|---|---|---|
| `dune runtest` (as CI) | n/a | 8/8 pass, exit 0 | raw/unit/unit-arms.txt |
| #47 tests on main's `ring.ml` | test binary loops, killed at 120 s | n/a | same |
| #47 tests on #46's `ring.ml` | 4 errors, 2 failures, but `dune runtest` exit 0 (`run_test_tt` sets no exit code) | n/a | same |
| 2^32 wrap, in one process | FAIL (earlier run) | OK, 4294977400 in order, exit 0 | raw/wrap/wraptest-pr47.txt |
| Client writes `req_prod=1` < `req_cons=3` (live) | firewall dead (`allocation failure during minor GC`), client fails | same domain 4265, CPU 0.1 s -> 0.1 s over 10 s, client ping/DNS/UDP/HTTP OK, no console line | raw/live/out/back-*/ |
| Net qube writes `rsp_prod=0xfffffff0` (live) | `--psc-` crashed, then gone | `-b----` running, CPU 0.1 s -> 0.1 s, no console line | raw/live/out/front-*/ |

The client check after the net qube attack times out on #47, but that's an artefact of the harness: the injector unbinds the net qube's `xen-netback` first. The proof README says so, and the reply doesn't use it. Bare-metal Qubes OS 4.3.2 host, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da, KSM off. The 4 throwaway qubes and the staged kernels were removed (0 left; START/END in the host's SWAP.log).

| Item | Kind | Text | Council |
|---|---|---|---|
| JUDGE-QUEUE/items/RESUBMIT-V3-mirage-shared-memory-ring-reply-47.json | comment on #47 | PR-47-retest/reply-47.txt | reply round 1 clean (GPT 6.3 Astra), RESPONSES.md written |
| JUDGE-QUEUE/items/RESUBMIT-V3-mirage-shared-memory-ring-close-46.json | close-with-comment on #46, after the reply | PR-47-retest/close-46.txt | reply round 1 clean (GPT 6.3 Astra), RESPONSES.md written |

Proof folder: proof-for-publish/mirage__shared-memory-ring__47-retest/ (README.md by Claude Opus 5.5; check-ignore clean).

style-check `--kind reply`: reply 0 FAIL, 3 WARN (W12 possessives "#45's", "firewall's ... peer's", "#46's": kept as the maintainers' own register, short and clear); close 0 FAIL, 0 WARN. Proof README `--kind issue`: 0 FAIL, 5 WARN (identifier density on a log page that has to name the exact commits, packages and files).

Models: verification, harness changes, fact sheets, proof README, the post-cut edits and the disclosure sentences were done by Claude Opus 5.5 (this session, every assistant message claude-opus-5-5). prose_writer.py also ran on claude-opus-5-5. Both council rounds (cut and reader) ran on GPT 6.3 Astra. No Gemini model wrote anything.

---

# RESUBMIT-V3-mirage-shared-memory-ring: SUMMARY

Writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5; every assistant message in attempt-1, attempt-2 and this run). Fable was unavailable at each start (err.log).

| PR | keep or rewrite | commits | diff before and after (vs main) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| mirage/shared-memory-ring#46 | rewrite (first version by Gemini 4 Carbon, every line rewritten here) | 11f3774 test runner; d45e674 fix; d3dfeaf tests (head d3dfeaf00ffaa65daa27a633a674c002a3a4c79c, tree 4bff1561946893a26355b72c462ebe8cc461e6b9) | before (PR head 7b0bbbc2): one commit mixing fix and tests, lib/ring.ml +38/-16; after: 3 files changed, 64 insertions(+), 15 deletions(-), the same as round 4's tree 3329fc1e | dune runtest exit 0 at all three commits; new cases fail on main and with the fix reverted, pass on head; 2^32 in-process wrap run main FAIL / branch OK on d3dfeaf's ring.ml | proof-for-publish/mirage__shared-memory-ring__46-v3/ (live bare-metal runs with a firewall built from d3dfeaf, sha256 0ae29f1c..., KSM off, boot_ids in the logs) | JUDGE-QUEUE/items/RESUBMIT-V3-mirage-shared-memory-ring-PR-46.json (pr-revision, [bug:mid]) |

## Council record

- RESUBMIT-V3-mirage-shared-memory-ring-PR-46: round 1 plan, round 2 patch, round 3 shape (shrink, applied), round 4 shape on 3329fc1e (shrink, two removals applied, giving 4bff1561), round 5 shape on 4bff1561 (GRANT-ROUND-5): **ship**, 0 blocking points. Critic GPT 6.3 Astra (openai family) in every round. RESPONSES.md in every round.
- RESUBMIT-V3-mirage-shared-memory-ring-PR-46-body: round 1 prose (cut-only + reader, GPT 6.3 Astra): clean. All 12 cuts taken, then two skimmed sentences deleted and one whitespace fix (RESPONSES.md). The title had 0 cuts. The final body and title are the files of this round plus the listed edits.

## Model record (per step)

- finding: unknown (attribution.json)
- verification: earlier Claude Opus 5.5 (L6-e2e-mirage); this lane Claude Opus 5.5 (unit, wrap, build, live runs)
- code: Claude Opus 5.5, this lane
- review: earlier Claude Opus 5.5 (MV); council GPT 6.3 Astra (rounds 1-5 and the prose round)
- text: Claude Opus 5.5 (prose_writer.py clean context, then this lane's edits); GPT 6.3 Astra cuts
- kind judgement: Claude Opus 5.5, GPT 6.3 Astra agreed ([bug:mid], DoS only)

## style-check WARNs

- body.md: S6 long sentence (two cases): "The consumer now computes the distance ..." is the cut critic's own wording, kept as cut; the disclosure sentence is one sentence by rule.
- shape (--git): old-tests, 8 lines removed from lwt_test.ml: the runner change replaces the hand-written argument parser and run_test_tt call with run_test_tt_main, so dune runtest fails when a case fails.
- proof README: identifier density (file paths, versions and function names a proof page needs).

## palainp

His last comment (#45, 2026-12-15 13:17 UTC) agreed that the other end controls the shared value, so the problem triggers well before 2^32 packets. We answered at 16:27 UTC. #46 has no comments. The revision answers his point. Notifications across the 2^32 wrap stay open as a tracker note; the body claims nothing about them.

## Cleanup

Every throwaway qube (e2e-r46-*) and kernel directory on perf2bm was removed (checked: NO_R46_QUBES, NO_R46_KERNELS), and so were the scratch dirs /root/e2e/R46/smr46-r5. No VM was started on aws3 or aws4.

## Hold fix 1 for reply-47 (16 Dec, 10:45-10:54 UTC, Claude Opus 5.5)

| item | change | rounds | style-check | queue item |
|---|---|---|---|---|
| reply-47 | deleted the false "#46 had a separate commit for the exit code." (reply and fact sheet); deleted the unproven "the hostile peer's ring stopped"; proof link back to PROOF_URL so the page is republished with a model table free of host, session and lane names | round 2 plan (GPT 6.3 Astra, 2 blocking, both fixed), round 3 reply cut-only (clean, one cut narrowed back to "it logged nothing") | 0 FAIL, 2 W12 warnings kept with reasons in round-3/RESPONSES.md | items/RESUBMIT-V3-mirage-shared-memory-ring-reply-47.json, updated in place, sha256 96808ee9 |

Models for this step: Claude Opus 5.5 (plan, edits, responses, item; every assistant message of this session), GPT 6.3 Astra (plan critique, cut and reader). The close-46 and PR-46 items are unchanged.
