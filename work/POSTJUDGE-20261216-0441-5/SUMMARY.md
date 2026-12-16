# POSTJUDGE-20261216-0441-5

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; all 59+ assistant messages of this session so far, no fallback). Final live reads 2026-12-16T04:53:58Z; verdicts written 04:56Z.
skills loaded: qubes-description-quality, qubes-submission-council (read in full), clear-human-communication, qubes-code-quality and qubes-maintainer-review rules as summarised in AGENTS.md and the brief; 2026-12-16T04:48Z

## Verdicts

| Item | Target | Decision | Reason | style-check (--kind issue) |
|---|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386 | QubesOS/qubes-issues#11386 [sec:low] | post | The 16 Dec hold is answered: the proof page at 3cd44ae4 has the per-step model list, the disclosure names AI finders, and the hold round is clean; every claim is in the proof logs. | exit 0, 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401 | QubesOS/qubes-issues#11401 [bug:low] | hold | Linked proof page (d881b502) has no "Models used for each step of QubesOS/qubes-issues#11401" section; everything else passes. Also: fix PR core-admin-client#545 is [bug:mid] against the issue's [bug:low]. | 0 FAIL, 1 WARN (S6 long sentence, line 7) |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402 | QubesOS/qubes-issues#11402 [bug:low] | hold | Same: no per-step model section on the 0df49308 page; same #545 tag mismatch. | 0 FAIL, 1 WARN (lead names `qvm-backup-restore`) |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403 | QubesOS/qubes-issues#11403 [bug:low] | hold | Same: no per-step model section on the 8c6daa1d page. | 0 FAIL, 3 WARN (W11 line 19, S6 lines 36 and 56) |
| RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405 | QubesOS/qubes-issues#11405 [bug:low] | hold | Same: no per-step model section on the b19c7e83 page. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418 | QubesOS/qubes-issues#11418 [bug:low] | hold | Same: no per-step model section on the 9f1cb76a page; its README lead also still argues the old security framing. | 0 FAIL, 0 WARN |

No item is a `mail`; every item got a verdict.

WARN notes (none blocks; all are on held items, and the writer lane may answer them on requeue): 11401 line 7 is a two-clause summary sentence that reads cleanly; 11402's lead names the command the user types, which D3.3 allows; 11403 line 19 names `setpci` and BAR0 because the reader has to type them, line 36 is the cause sentence, and line 56 is the disclosure sentence.

## What fixes the five holds

The pipeline step that added the per-step model section for 11386 (models_step.py, from the item's `models` record) has not run for these five items. No tracker commit has a `<!-- models: QubesOS/qubes-issues#N -->` block for them. Run it, repoint each body's proof link to the new commit, and requeue. A re-judge then needs only a fresh live read, because council, claims, authorship and style already pass. Separately, the orchestrator should retag QubesOS/qubes-core-admin-client#545 from [bug:mid] to [bug:low] so it shares the tag of #11383, #11401 and #11402. For 11418, the proof README lead should match the bug framing.

## Steps and models (from transcripts)

| Item | Text writer | Lane edits | Council critic | Transcript check |
|---|---|---|---|---|
| 11401, 11402, 11403 | Claude Fable 5.1 (writer logs) | Claude Opus 5.5 | GPT 6.3 Astra (rounds 1-2) | RESUBMIT-V3-ISSUES-qi-12/out.jsonl: 350 msgs, all claude-opus-5-5 |
| 11405, 11418 | Claude Opus 5.5 (writer logs) | Claude Opus 5.5 | GPT 6.3 Astra (11405 rounds 1-2, 11418 rounds 1-3) | RESUBMIT-V3-ISSUES-qi-13/out.jsonl: 300 msgs, all claude-opus-5-5 |
| 11386 | Claude Opus 5.5 (prose_writer.log) | Claude Opus 5.5 | GPT 6.3 Astra (two councils, 2 rounds each) | RESUBMIT-V3-ISSUES-qi-4 out.jsonl + attempt-1 + attempt-2: 568 msgs, all claude-opus-5-5 |

None of these texts has a Gemini span. Findings and verification, per item records and attribution.json: 11386 finder unknown, earliest test Gemini 4 Carbon, live runs Claude Opus 5.5; 11405 finder Claude Fable 5.2, verification Gemini 4 Carbon; 11418 Claude Fable 5.2 with Gemini lanes, verified across GPT, Gemini and Claude; 11401, 11402 and 11403 finder unknown, live runs by Claude models. Judging: Claude Opus 5.5 (this session).

Files: verdicts in JUDGE-QUEUE/verdicts/, copies in verdict-copies/, style-check outputs in style-check/.
