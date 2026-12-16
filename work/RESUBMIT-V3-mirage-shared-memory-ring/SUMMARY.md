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
