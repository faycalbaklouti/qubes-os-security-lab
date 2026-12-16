# POSTJUDGE-20261216-0708-4

skills loaded: qubes-description-quality, qubes-submission-council, qubes-maintainer-review and clear-human-communication rules (via AGENTS.md and the queue README) 2026-12-16T07:16Z
Judge model: anthropic/claude-opus-5-5 (this session's transcript: every assistant message is claude-opus-5-5). No council round was run again, nothing was edited, nothing was posted.

| Item | Decision | Reason | Style check (--kind issue, exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403 | post | The earlier hold (no per-step model list) is fixed at proof commit 135db2a4. Live issue unchanged, no comments, council clean. | 0 FAIL, 3 WARN: W11 line 19 is the typed setpci command; S6 line 36 is one cause sentence quoting the C expression; S6 line 56 is the required disclosure sentence |
| RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405 | post | The earlier hold (no per-step model list) is fixed at 135db2a4. Live issue unchanged, no comments, council clean. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418 | post | The earlier hold is fixed (model list at 135db2a4). The live body still equals our 15 Dec edit, no comments, council clean. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364 | hold | Tracker commit 09379868 ("proofs: add 32 proof folders") cut proofs/QubesOS__qubes-core-agent-windows__21/ down to README.md and release-check.txt, deleting 25 files (run logs, traces.md, screenshots). The body's fold lines (pid 3524/5032, the Notepad title, bare-metal) and its "full log, the full-screen screenshots" sentence are on no page at 135db2a4. Fix: the publisher restores the files from ce180424 next to release-check.txt and repoints the body's proof link (URL only, no new council round). The v4.2.2 point from the 03:56Z hold is fixed by release-check.txt. | 0 FAIL, 1 WARN: W11 line 39 is the policy rule and path the reader types |
| RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359 | post | Live issue unchanged, no comments. Round 4, granted by the orchestrator, is clean, with one recorded restoration. Every claim is on the #251 proof page at 135db2a4. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382 | post | Live issue unchanged, no comments. Round 4, granted by the orchestrator, is clean, and the body is the round-4 cut plus the proof repoint. Every claim is on the #49 proof page at 135db2a4. | 0 FAIL, 1 WARN: the lead names the label value, which is the user-set input that triggers the bug, not code |

Style-check outputs: /srv/qubes-lab/runs/completion-20261212/POSTJUDGE-20261216-0708-4/stylecheck/<issue>.txt. No mail items were in this batch.

## Steps and models (from the transcripts and records)

| Item | Text | Council critics | Verification / finding |
|---|---|---|---|
| 11403 | Claude Fable 5.1 (writer.log), author fixes by Claude Opus 5.5 (lane transcripts on aws2: all claude-opus-5-5) | GPT 6.3 Astra (rounds 1 and 2) | verification Claude Opus 5.5; finding unknown |
| 11405 | Claude Opus 5.5 (writer.log and lane transcripts) | GPT 6.3 Astra | finding Claude Fable 5.2, verification Gemini 4 Carbon |
| 11418 | Claude Opus 5.5 | GPT 6.3 Astra (rounds 1 to 3) | finding Fable 5.2 with Gemini lanes; verification GPT, Gemini and Claude; kind bug:low by GPT and Gemini |
| 11364 | Claude Opus 5.5 (writer.out and lane transcripts, anthropic and ai-gateway-anthropic routes) | GPT 6.3 Astra | verification Claude Opus 5.5; finding unknown |
| 11359 | Claude Opus 5.5 | GPT 6.3 Astra (rounds 1, 2, 4 title); Gemini 4 Neon as fallback, DELETE cuts only (rounds 3 and 4 body) | verification Claude Fable 5.2; finding unknown |
| 11382 | Claude Opus 5.5 | GPT 6.3 Astra (rounds 1, 2, 4); Gemini 4 Neon, DELETE cuts only (round 3) | verification Claude Opus 5.5; finding unknown |
| all six (judging) | Claude Opus 5.5 (this lane) | - | - |

The transcripts are /srv/lanes/<lane>/out.jsonl and attempt-*/out.jsonl on aws2 (this host). lanes4 can't be reached, and none of these lanes ran there.

## Notes for the orchestrator

- The publisher's commit 09379868 deleted files from an already published proof folder (QubesOS__qubes-core-agent-windows__21). The other five folders here weren't touched, but the other 31 folders in that commit may have lost files the same way and are worth checking.
- The model table for #11359 credits GPT 6.3 Astra for council rounds 1 to 3. GPT returned an empty cut in round 3, and Gemini 4 Neon (also listed) did that round. No model is missing, so this didn't block the item.
- The final live reads (2026-12-16T07:33Z) hit the shared rate limit twice and went through on retry. Every target's title and body still matched the 06:16Z snapshot.
