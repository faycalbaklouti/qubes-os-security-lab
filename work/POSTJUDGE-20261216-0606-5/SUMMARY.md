# POSTJUDGE-20261216-0606-5: summary

All six items get a "post" verdict. Each is an issue-edit of our own open qubes-issues issue. The bodies are byte for byte the last clean council round's cut text. The only extra changes are the ones recorded in that round's RESPONSES.md and the published proof permalink. Every claim appears on the linked proof page, which also has the per-step model list. Style-check gives 0 FAIL. The live read at 06:26Z showed no change since the 06:16Z snapshot.

skills loaded: qubes-description-quality, qubes-submission-council (clear-human-communication, qubes-code-quality and qubes-maintainer-review rules from AGENTS.md in context) 2026-12-16T06:15Z

| item | decision | reason | style-check (`--kind issue --repo QubesOS/qubes-issues --title <title>`) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369 | post | council rounds 1-3, round 3 clean, two reverts recorded; claims on the re-check page at f9fef3fa (16daf53b plus the model section only); title unchanged | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373 | post | rounds 1-3 clean; new title from the round-2 cut; supersedes the held qi-4 item | 0 FAIL, 1 WARN |
| RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375 | post | rounds 1-3 clean; title from the round-2 input (cut rejected with reason) | 0 FAIL, 1 WARN |
| RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376 | post | rounds 1-3 clean; two post-cut changes recorded, one weakens a claim to a marked inference | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378 | post | rounds 1-3 clean; one deletion after the cut | 0 FAIL, 1 WARN |
| RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383 | post | rounds 1-2 clean; title unchanged | 0 FAIL, 1 WARN |

Verdicts: `JUDGE-QUEUE/verdicts/<id>.json`. Style-check output: `style-check/` in this lane dir.

## WARNs, one sentence each

- #11373, W11 on the clean-up step: the identifiers are the commands and the `clockvm` preference a reader must type to undo the test.
- #11375, W11 on the cause sentence: the script and the two strings it compares are what a maintainer must find.
- #11378, lead: sentence 1 contains `+` in backticks, which is the character the bug turns on, not a code name.
- #11383, lead: sentence 1 names `qvm-backup-restore --verify-only`, the command the user runs, which is already in the title.

## Points for the orchestrator (not blocking)

- #11369: maintainers labelled it `security`, and the title keeps `[feat:mid]`. The demonstrated effects are a covert channel between cooperating qubes and an AVX-activity signal under a forced non-default setting, so the sec grounds can't be filled. The reason is in the item notes and in round-1 RESPONSES.md. The owed reply to ryrona2 is the separate item EXP-U57-11369-FABLE-A2-reply, which is in another judge's prejudge slot. The unchanged title was first written by Gemini 4 Neon. This edit doesn't touch it: the item's title equals the live title byte for byte.
- #11383: the body calls it the verify-only case of #3498, which maintainers label `security` and `P: major`. I agree with `bug:mid`: whoever holds the backup can already delete it, so no boundary is crossed. The item notes already ask the kind judge to look at the pair.
- Anonymous API: aws2's quota was used up by other lanes, so the final live read ran from the lab host (public data, its own quota, 18 calls).

## Steps and models (from the transcripts)

| step | model |
|---|---|
| finding | unknown for all six (RESUBMIT-ATTRIB/attribution.json; proof pages say so) |
| verification | #11369: Gemini 4 Neon (first measurements), Claude Opus 5.5 (re-check), Claude Fable 5.2 (source check). #11373: Claude Opus 5.5. #11375: Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon. #11376 and #11378: Claude Fable 5.2 and Gemini 4 Carbon (review), Claude Opus 5.5 (live runs). #11383: Claude Fable 5.2 (14 Dec run), Claude Opus 5.5 (#545 port, tar check) |
| body text | Claude Opus 5.5 (prose_writer.py, writer.log). Lane transcripts: RESUBMIT-V3-ISSUES-qi-6 has 430 anthropic plus 45 ai-gateway-anthropic messages, all Claude Opus 5.5. RESUBMIT-V3-ISSUES-qi-7 has 435 anthropic Claude Opus 5.5 messages. No other family answered in either |
| cuts and readers, plan critique | GPT 6.3 Astra (council rounds 1-3) |
| titles | Claude Opus 5.5, with GPT 6.3 Astra cuts. #11369's title by Gemini 4 Neon is unchanged |
| kind and priority | the writer lanes (Claude Opus 5.5), SEC-KIND-XFAM (Claude Opus 5.5); this judgement Claude Opus 5.5 |
| this judgement, verdicts, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5, this session) |

No council round was re-run. Nothing was posted, edited, claimed or moved in JUDGE-QUEUE apart from the six verdict files.
