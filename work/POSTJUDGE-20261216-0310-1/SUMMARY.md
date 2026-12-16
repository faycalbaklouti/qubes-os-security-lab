# POSTJUDGE-20261216-0310-1: judge verdicts

skills loaded: qubes-submission-council qubes-description-quality (D-rule sections) 2026-12-16T03:13Z

Both items are on hold. Nothing was posted or edited, and no item, body, claim or held file was touched.

| Item | Decision | Reason | Style check (exact approved bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320 | hold | The council record has no PLAN.md, and the new title (component prefix dropped) is in no council round. The body passes every other check: it is the round-1 cut text minus one skimmed sentence, the claims are on the published proof page at tracker 2bf6355e, and it agrees with HW42's latest comment. Fix: lane RESUBMIT-V3-ISSUES-qi-5 writes PLAN.md and runs one council round on the exact title and body, then requeues. | 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358 | hold | Same council gaps: no PLAN.md, and the new title is in no round. Also, fix PR QubesOS/qubes-core-admin-client#543 is still `[bug:mid]`, and its retitle item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 is held, so posting `[sec:low]` now would split the tags of the issue and its fix. The grounds pass, and `sec:low` agrees. Fix: PLAN.md plus one council round from lane RESUBMIT-V3-ISSUES-qi-5, then release together with the #543 item once its tracker fix lands. | 0 failures, 1 WARN: S6 semicolon in "`work` is any qube; `store` holds the backup." The council cut introduced it. It is one short, clear sentence, so it is acceptable. |

Verdicts: `JUDGE-QUEUE/verdicts/<id>.json`. Style-check output: `style-check.txt` in this folder.

## Evidence checked

- Live final read at about 03:17Z (anonymous API, 3 calls): both issues are open, and both live bodies match `current_body_sha256`. #11320 has six comments, the last by HW42 at 2026-12-03T16:38:22Z. #11358 has none.
- Snapshot taken at 2026-12-16T03:03:15Z: #543 `[bug:mid]`, QubesOS/qubes-core-admin#1032 `[sec:low]`, QubesOS/qubes-core-agent-linux#705 `[bug:mid]`, all open.
- Code claims checked in the source:
  - qubes-core-agent-linux 573c5c05 firewall.py L658-664 has `meta iifname != "vif*" accept` under policy drop.
  - 85-admin-backup-restore.policy grants admin.vm.List and admin.vm.Create.* to `@tag:backup-restore-mgmt`.
  - `finalize_tags()` on client v4.3.36 and on main of 15 Dec removes only backup-restore-in-progress, and the next restore start discards the tag.

## Models for each step (from transcripts on aws2)

| Step | Model |
|---|---|
| Issue texts (both) | Claude Opus 5.5: prose_writer sessions with 3 assistant messages each, all anthropic/claude-opus-5-5 |
| Lane edits, FACTS, proof READMEs, queue items | Claude Opus 5.5: lane out.jsonl, 485 assistant messages, all anthropic/claude-opus-5-5 |
| Council cut and reader, round 1 | GPT 6.3 Astra |
| Kind of #11358 | sweep SEC-KIND-SWEEP-20261214: GPT 6.3 Astra (120 messages) and Gemini 4 Neon (215); cross-check SEC-KIND-XFAM: Claude Opus 5.5 (860) |
| Earlier finding and verification | as in each item's `models` record and on the proof pages (the #11320 finding: unknown) |
| This judgement | Claude Opus 5.5 (this session's transcript: all anthropic/claude-opus-5-5) |
