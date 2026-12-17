# EXP-U33-XFAM summary

This lane is the independent cross-family review of audit lane EXP-U33 and its verifier EXP-U33-ver. Verdicts are in VERDICTS.md. In short:

- **U33-F01 (xenvbd live `sector-size` change, SG walk past the list): confirmed [sec:mid].** A compromised qube that provides a block device to a Windows qube receives pages of unrelated Windows guest memory. This was shown live twice with the stock QWT 4.3.0-1 driver, with zero leaked in the control and patched runs. The verifier's stronger claim holds only in part. Another process's memory leaked once. The attacker can't choose which pages leak. The "writable grants on reads" part follows from the code but was never observed.
- **F02, F03, F04, F05, F07a, F07b, F09: bugs, not security.** Each is DoS-only or stays inside the qube.
- **F08a and F08b (QWT-NG): bugs, not security.** I'd lower both from mid to low.
- **F06: refuted as security.**
- **No duplicates** of F01 upstream or in our records.

## Model record

| Step | Model |
|---|---|
| Intake: both lanes' summaries, findings, judge items, raw logs, PoC scripts | anthropic/claude-opus-5-5 |
| Log provenance and model-mix measurement from both lanes' transcripts | anthropic/claude-opus-5-5 |
| Code re-reading at the cited commits (xenvbd, xenbus, xeniface, xenvif, libxenvchan, qrexec-wrapper, QWT-NG) | anthropic/claude-opus-5-5 |
| Threat-model and routing research (Xen SUPPORT.md, win-pv-devel msg00075, QSB-082 and XSA-403, Qubes device-handling doc, qubes-issues#11362, QWT-NG ADRs, Qubes updates proxy config) | anthropic/claude-opus-5-5 |
| Duplicate searches (tracker, submissions.md, JUDGE-QUEUE, GitHub, win-pv-devel archives) | anthropic/claude-opus-5-5 |
| Verdicts, and the texts NOTES.md, VERDICTS.md, SUMMARY.md and STATUS | anthropic/claude-opus-5-5 |

This session's transcript has 48 assistant messages, all `anthropic/claude-opus-5-5`, from 14:45 to 15:10 UTC at the time of writing. No refusal fallback answered. No Gemini model wrote any part of this review.

I made no lab runs, started no subagents, and posted, pushed or mailed nothing. Section 1 of VERDICTS.md ("Not rerun") says why no rerun was needed.

## Model mix of the reviewed lanes (measured from their transcripts)

| Lane | Assistant messages | What each model actually did |
|---|---|---|
| EXP-U33 (finder, 3 sessions) | Fable 5.2: 36; Gemini 4 Neon: 291; Gemini 4 Carbon: 111; Opus 5.5 via gateway: 71 | Fable did orientation only. Gemini wrote every patch, harness, report and proof README and ran every live test. All 71 Opus messages were connection errors. |
| EXP-U33-ver (verifier) | Opus 5.5: 90 (13:01-13:36, 13:42-13:43, 14:22-14:25); Gemini 4 Neon: 80 (13:36-13:38, 13:43-14:20, 14:26-14:42) | Opus did the PoC design, `run_f01.sh`, the patch review and the code and duplicate evidence. Neon ran every live arm and wrote `reg_4k.sh`, the proof README, the mail text, the queue item and SUMMARY.md. |

Both lanes' own model records are wrong in places (VERDICTS.md section 5). The judges' `Models used:` lines must come from the table above, not from those records.

## What the orchestrator needs to act on

1. F01 is a confirmed security issue under the Qubes threat model, and it is outside Xen's security scope (SUPPORT.md:559-563).
   - Next step: a Fable writer lane writes a plain win-pv-devel bug report that describes the fix shape, followed by a short public qubes-issues ticket `[sec:mid]` that links to it. Both go through the council.
   - Keep `JUDGE-QUEUE/items/EXP-U33-ver-xenvbd-sector-size-report.json` and `EXP-U33-xenvbd-sector-size-sg-rfc.json` unsent. Both are Gemini-written, and the RFC patch also has the BUSY-to-ERROR regression.
2. Both F01 proof READMEs were written by Gemini and need an Opus or Fable rewrite before they are published. The raw logs can be published as they are.
3. No sendable tested fix exists for F01. The tested <public-ip> patch is Gemini-written and has the regression, and the reworked fix shape hasn't been built or run. That is fine for the upstream route, a description, but any patch we publish needs a Fable rewrite and a rerun of the verifier's perf3bm arms.
4. F08a, F08b and every other item stay tracker-only (non-security stop). For any of them, `findings.json` names Fable as the patch author, which is wrong: Gemini wrote all of those patches.

## Files

- `NOTES.md`: the `skills loaded` line and the reviewer model.
- `VERDICTS.md`: the first line holds the counts, then one row per finding and sections on F01, F06, F08, the verifier's calls, and the record corrections.
- `SUMMARY.md`: this file.
- `STATUS`: written last.
