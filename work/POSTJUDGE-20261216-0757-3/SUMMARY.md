# POSTJUDGE-20261216-0757-3

I judged six issue-edit items, all rewrites of our own open QubesOS/qubes-issues bodies and titles. Five are approved to post. One is held because its proof page gives a wrong model record. Verdicts are in JUDGE-QUEUE/verdicts/<id>.json, style-check output is in style/<id>.txt, and copies of the verdicts are in verdicts-copy/.

skills loaded: qubes-description-quality, qubes-submission-council (with the JUDGE-QUEUE README) 2026-12-16T08:04Z. The other skills in the brief (qubes-code-quality, qubes-maintainer-review, clear-human-communication) were not opened: no item carries code and nothing was posted. No context compaction happened.

| item | decision | reason | style-check (--kind issue, exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381 | hold | The text row of the proof page's model table (135db2a) credits Gemini 4 Neon with round-3 cuts. Both of those cuts were reverted, so the body is Claude Opus 5.5 text with only GPT 6.3 Astra round-2 cuts. The 04:53Z pre-judge asked for this fix and it wasn't made. Fix: lane RESUBMIT-V3-ISSUES-qi-10 drops "and Gemini 4 Neon (round 3)" from models.text, the orchestrator reruns models_step.py for this id, then a re-judge needs only a fresh live read. Every other check passes. | 0 FAIL, 1 WARN (lead names `qvm-device webcam list`, the command the user runs and the symptom) |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11384 | post | Round-3 clean cut plus the recorded usb.ids restoration and the new permalink. The model table at 135db2a matches the transcripts. No comments. | 0 FAIL, 1 WARN (lead names `&`, the trigger character, not code) |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399 | post | Round-2 clean cut text with only the permalink moved to f9fb095, which adds the model table and the main comparison the 04:56Z hold asked for. No comments. | 0 FAIL, 2 WARN (S6 long sentence and semicolon, both in the cause sentence; the semicolon sits inside "(4.3.15; the same on main)") |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401 | post | Round-2 clean cut minus one recorded sentence, plus the new permalink. The tag follows PRIORITY-qubes-issues-11401 (`tag: [bug:low]`). | 0 FAIL, 1 WARN (S6 on the summary's first sentence, one symptom with its trigger) |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402 | post | Round-2 clean cut minus one recorded sentence, plus the new permalink. Our two replies answered ben-grande's comments, and none of them quotes the body. The tag follows PRIORITY-qubes-issues-11402 (`tag: [bug:low]`). | 0 FAIL, 1 WARN (lead names `qvm-backup-restore`, the command the user runs) |
| RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321 | post | sec:mid, grounds pass. The title went through council round 3 (clean). The model table at f9fb095 names Kimi K3 and Claude Opus 5.5 for verification, as attribution.json records. The live body equals the snapshot the item names. | 0 FAIL, 1 WARN (W11 on the release line: package version and firewall qube are the release facts) |

## Notes for the orchestrator

- The fix PR QubesOS/qubes-core-admin-client#545 is titled `[bug:mid]`, while #11401 and #11402 carry `[bug:low]` from their priority verdicts. The PR also fixes #11383, so its tag is the orchestrator's call. I didn't hold the issue edits for it.
- Live read: the anonymous API quota dropped from 32 to 0 between my check and my reads (other lanes share it; reset 09:01:26Z). So the final read at 2026-12-16T08:16:00Z came from each github.com issue page's embedded data: raw body, title, state, updatedAt, comment count and timeline. All six bodies match the 07:20:38Z snapshot by sha256, the titles match, and `updatedAt` hasn't changed.
- `last_other_activity_seen` is empty for the five issues with no comments and 2026-12-12T17:59:15Z (ben-grande) for #11402.
- No mail items were in this batch.

## Models, from the transcripts

| step | model |
|---|---|
| this judge (every check and verdict) | Claude Opus 5.5 (all 83+ assistant messages anthropic/claude-opus-5-5; PI_MODEL claude-opus-5-5) |
| writer lane RESUBMIT-V3-ISSUES-qi-10 (fact sheets, plans, restorations, items) | Claude Opus 5.5 (out.jsonl and attempt-1, attempt-2 on aws2: only anthropic/claude-opus-5-5) |
| writer lane RESUBMIT-V3-ISSUES-qi-12 | Claude Opus 5.5 (out.jsonl and attempt-1: only anthropic/claude-opus-5-5) |
| writer lane RESUBMIT-V3-ISSUES-qi-2 | Claude Opus 5.5 (out.jsonl and attempt-1..4: anthropic/claude-opus-5-5, 18 messages through ai-gateway-anthropic/claude-opus-5-5) |
| body text, #11381, #11384, #11321 | Claude Opus 5.5 (prose_writer model=claude-opus-5-5) |
| body text, #11399, #11401, #11402 | Claude Fable 5.1 (writer.log model=claude-fable-5-1) |
| cut-only council rounds and readers | GPT 6.3 Astra; Gemini 4 Neon for #11381 round 3 (both cuts reverted, so critique only), #11402 round-1 plan critic and round-2 title reader |
| findings (attribution.json) | Gemini 4 Carbon (#11381, #11321), Gemini 4 Neon (#11399), unknown (#11384, #11401, #11402) |
| verification (attribution.json, proof READMEs) | Claude Opus 5.5 for all six; also Kimi K3 (#11321), Gemini 4 Neon (#11399), Claude Fable 5.2 (#11401 script, #11402 14 Dec run) |
