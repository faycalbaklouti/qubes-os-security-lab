# POSTJUDGE-20261216-0708-5

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, all 31+ assistant messages of this session's transcript). Verdicts written 2026-12-16T07:27:47Z. Final live read of the targets at 2026-12-16T07:24:10Z (anonymous API from the lab host; the aws2 quota was used up). No mail items were in this batch.

| Item | Decision | Reason | Style-check (exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330 | hold | The release line says "4.3.18-1 fails the same assertion", but no page the new body links shows 4.3.18. The evidence is only in the old body's `traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt` at d99ad3fb. Lane RESUBMIT-V3-ISSUES-qi-8 should link that trace or drop the parenthetical, record the change and requeue. All other checks passed. | 0 FAIL, 1 WARN (the lead names `qubes-guid`, the program that aborts) |
| RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331 | post | Round-4 cut title and body byte for byte, plus the proof permalink. Every claim is on the linked pages, and the live issue is unchanged since 3 Dec. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391 | post | Retitle to `[sec:high]` per the orchestrator decision, SEC-KIND-XFAM and the maintainers' `security` and `P: major` labels. The four grounds come first, and the claims are on the proof page or in fepitre's #275. The live issue is unchanged since 15 Dec 10:06Z. | 0 FAIL, 2 WARN (the lead is the attacker clause the grounds need first; S6 is the single required disclosure sentence) |
| RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365 | post | Round-4 cut plus recorded spacing fixes and the permalink. The live body matches `current_body_sha256`, and the text follows marmarek's 11 Dec comments. | 0 FAIL, 4 WARN (two on the Expected line, which the template keeps to one line naming its source; two on the single required disclosure sentence) |

Style-check outputs: `/srv/lanes/POSTJUDGE-20261216-0708-5/scratch/style-<n>.txt` on aws2, run as `style-check --kind issue --repo QubesOS/qubes-issues --title <title> <body>`.

## Steps and models (from the transcripts)

| Item | Finding | Verification | Text | Council critics | Kind |
|---|---|---|---|---|---|
| 11330 | Gemini 4 Neon (attribution.json) | live 4.3.2 re-run by Claude (RESUBMIT-ISSUES-qi-1 on aws2: Fable 5.2, Fable 5.1, Opus 5.5; GPT 6.3 Astra critics) | Claude Opus 5.5 (qi-8 transcripts: only `anthropic/claude-opus-5-5`; prose_writer `model=claude-opus-5-5`) | GPT 6.3 Astra | `[bug:low]` kept by Opus 5.5; agreed here |
| 11331 | Gemini 4 Neon | as 11330 | Claude Opus 5.5 | GPT 6.3 Astra | `[bug:low]`; agreed here |
| 11391 | unknown (no attribution entry) | original container runs unknown; kind by SEC-KIND-SWEEP (GPT 6.3 Astra and Gemini 4 Neon) and SEC-KIND-XFAM (Claude Opus 5.5); maintainer fepitre wrote the fix #275 | Claude Opus 5.5 (including the one round-4 restoration edit) | GPT 6.3 Astra | `[sec:high]`; agreed here |
| 11365 | unknown | Claude Opus 5.5 and Gemini 4 Carbon (attribution.json); live 4.3.2 run | Claude Opus 5.5 (qi-9 transcripts: only `anthropic/claude-opus-5-5`) | GPT 6.3 Astra (round 2), Gemini 4 Neon (plan round 1, DELETE-only cuts in rounds 3 and 4) | `[bug:low]`; agreed here |

This judging: Claude Opus 5.5.

## Notes and follow-ups (not blocking)
- The qi-8 lane started a new run at 07:17Z while this judging ran. I re-hashed every planned file and item manifest at 07:27Z just before writing, and all of them matched what I checked.
- The 11391 release line names `qubes-builderv2 main, da52b9d`. The only support is the cause permalink at that commit; the container logs don't record the builder commit.
- The 11365 fold shows the lab qubes as work-a, work-b and test-firewall. The linked #1011 proof page (already public, also linked from the PR) still shows the lab names `e2e-l4-a11`, `e2e-l4-b11` and `e2e-l4-fws`, plus "nested Qubes OS 4.3.2 lab on AWS" and a boot_id. That is a docs-refresh follow-up for the proof page.
- 11391: our superseded QubesOS/qubes-builderv2#273 still reads `[bug:mid]` live. Its retitle is in lane RESUBMIT-V3-builderv2-2 and its SEC-KIND items.
- I left nothing under JUDGE-QUEUE claimed/, held/ or done/, and I edited no item, body or other lane's file. council.py was not run.
