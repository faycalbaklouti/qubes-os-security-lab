# POSTJUDGE-20261216-0708-2

skills loaded: qubes-description-quality, qubes-submission-council (read in full), with the AGENTS.md rules in context; 2026-12-16T07:15Z. No code items, so qubes-code-quality C8 did not apply.

Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5 for every assistant message of this session). I wrote none of these texts.

## Verdicts

All six are issue edits of our own issues. Every one is a post, written to JUDGE-QUEUE/verdicts/<id>.json at 2026-12-16T07:22:28Z.

| Item | Target | Decision | Reason | style-check (--kind issue) |
|---|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45 | mirage/shared-memory-ring#45 | post | New title drops the retracted Int32 claim; palainp's quoted sentence kept and corrected; all claims traced. | 0 FAIL, 3 WARN (W11 cause sentence; S6 on the quoted sentence; S6 disclosure sentence) |
| RESUBMIT-V3-ISSUES-other-4-privleap-11 | Kicksecure/privleap#11 | post | ArrayBolt3's quoted sentence kept byte for byte; reproduction on the built package; round 4 granted and clean. | 0 FAIL, 5 WARN (lead, S11, W11 all on the quoted sentence; S6 x2 on the disclosure sentence) |
| RESUBMIT-V3-ISSUES-other-5-Whonix-Installer-4 | Whonix/Whonix-Installer#4 | post | Short pointer to PR #5 with symptom, access limit, steps and decisive log lines. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-5-grub-49 | TrenchBoot/grub#49 | post | One problem only, symptom title, all QEMU numbers on the proof page. | 0 FAIL, 1 WARN (S11 branch versions in the Environment sentence, kept) |
| RESUBMIT-V3-ISSUES-other-5-kloak-59 | Whonix/kloak#59 | post | bug:low framing, AppArmor scope per case, before/after and regression traced. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-other-5-landing-zone-78 | TrenchBoot/landing-zone#78 | post | Symptom title, checked permalink, labelled harness lines, unsupported claim dropped. | 0 FAIL, 0 WARN |

Full style-check output for each item is in style/<item>.txt in this folder and in the verdict's style_check key.

Every WARN has its answer here. The WARNs on line 1 of privleap#11 and line 7 of shared-memory-ring#45 sit on sentences a maintainer quoted, which stay byte for byte (D3.8). The S6 WARNs on the last line are on the required one-sentence disclosure. The grub S11 WARN is the Environment sentence naming both branch versions, which the lane kept on purpose. The ring W11 is the cause sentence naming the two functions a maintainer has to find.

The earlier holds of 04:52-04:54Z all asked for the per-step model table on the proof page. It is now on every page the bodies link as their main proof (tracker 41496d65 for the ring, 135db2a4 for the others). The bodies' permalinks were moved there; the moves are the only differences from the last council round's cut text, apart from the two quoted-sentence restorations recorded in RESPONSES.md.

## Live reads

All six issues were read live with the anonymous API (issue, comments, timeline) at about 07:20Z. All are open. The only comments by others are palainp on #45 (15 Dec 11:30Z and 13:17Z, answered by our 16:27Z comment) and ArrayBolt3 on privleap#11 (13 Dec 15:57Z). After those reads the anonymous quota was at 0, so the linked PRs (shared-memory-ring#46, Whonix-Installer#5, kloak#60) were judged from the GitHub snapshot taken at 06:16:18Z, which shows no activity on them since 12 Dec.

## Follow-ups for the orchestrator (not blocking)

- The ring proof README (proofs/mirage__shared-memory-ring__46/README.md, line 61 at 41496d65 and at HEAD 135db2a4) still ends "The unit tests cover that arithmetic.", which our 15 Dec correction contradicts. A Claude-written README fix should replace it. The round-1 critic raised it, and the lane passed it on as out of its reach.
- The secondary harness links in grub#49 (proofs/TrenchBoot__grub__issue-49) and kloak#59 (proofs/Whonix__kloak__issue-59) still point at b3fd7c9d, which has no model table. The main proof page of each carries the table, so this doesn't block.

## Steps and models (from the transcripts)

| Step | Model |
|---|---|
| Text of all six bodies and titles | Claude Fable 5.1 (writer.log model=claude-fable-5-1 in each item folder) |
| Fact sheets, plans, post-cut edits, council answers | Claude Opus 5.5 (lane transcripts on aws2: RESUBMIT-V3-ISSUES-other-3/4/5 out.jsonl and attempt-*/out.jsonl, anthropic/claude-opus-5-5 only; other-5 attempt-1 has no assistant messages) |
| Council critiques (plan, cut, reader) | GPT 6.3 Astra (openai_gpt-6.3-astra.md in every round) |
| Findings and earlier verification | From the items' models records and proof pages: ring by Claude Fable 5.2 and Gemini 4 Carbon, plus a Claude Opus 5.5 wrap test; Whonix-Installer found by Gemini 4 Carbon and verified by Claude Opus 5.5; grub by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5; kloak by Claude Opus 5.5 and Gemini 4 Carbon; landing-zone harness by Claude Opus 5.5 (finder unknown); privleap re-run by Claude Opus 5.5 and confirmed by the maintainer |
| This judgement | Claude Opus 5.5 |

No mail items were in this batch. I ran no council rounds, started no subagents, and changed nothing under claimed/, held/ or done/.
