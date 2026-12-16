# POSTJUDGE-20261216-1018-1

skills loaded: qubes-description-quality, qubes-submission-council (read in full), with the qubes-code-quality, qubes-maintainer-review and clear-human-communication rules as given in AGENTS.md and the brief, 2026-12-16 10:22 UTC. No context compaction happened.

Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL of this session, no fallback). I wrote none of the judged code or text, posted nothing and edited no item, body or other lane's file.

Final live read: 2026-12-16T10:30:25Z through the anonymous API from the lab host. The aws2 quota was used up, and the lab host still had calls left. The snapshot was taken at 09:29:32Z.

| Item | Decision | Reason | style-check (exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381 | post | Rewrite of our own issue. Every claim is in t49.log and README at tracker 5a91aafd, and the proof page's model table is now correct (the 08:18Z hold is answered). The body is the round-3 input plus the pipeline's permalink, and the title is the round-2 cut. The issue has 0 comments and hasn't changed since 13 Dec. | --kind issue: 0 FAIL, 1 WARN. WARN lead names `qvm-device webcam list`: it is the command the user runs, which is the symptom itself. |
| RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374-sec | post | Retags our own issue to [sec:low], as PRIORITY-qubes-core-admin-1017 and the orchestrator (09:08Z) decided. All four grounds are in the Brief summary and every result is on the 1017-r2 page. GPT 6.3 Astra confirmed sec:low from the 14 Dec logs, and the live body equals current_body_sha256. | --kind issue: 0 FAIL, 4 WARN. W11 line 7: the deny-rule arguments are the boundary ground and can't be said in words alone. W11 line 11: the tested arguments are the "what was shown" ground, as on the proof page. Both S6 WARNs (long sentence, semicolon) are on the disclosure, which the rule requires as one sentence. |
| RESUBMIT-V3-mirage-shared-memory-ring-reply-47 | hold | "#46 had a separate commit for the exit code." is false for live mirage/shared-memory-ring#46: it has one commit (7b0bbbc2), and its lwt_test.ml still calls run_test_tt. That commit exists only in our held, unpushed #46 revision. Lane RESUBMIT-V3-mirage-shared-memory-ring should delete or correct the sentence, run one reply council round and requeue. Everything else passes, and palainp's new 09:43Z comment answers psafont about stdint and asks nothing of us. | --kind comment: 0 FAIL, 3 WARN. All three are W12 possessives ("#45's", "the firewall's console ... the hostile peer's ring", "#46's"), short and in the thread's own register. |

Style-check outputs: style/item1.txt, style/item2.txt, style/item3.txt in this folder.

## Notes for the orchestrator

- QubesOS/qubes-core-admin#1017 still shows [bug:low] live. Its revision item RESUBMIT-V3-core-admin-6-PR-1017 ([sec:low]; verdict set aside at 09:52Z) was held only because #11374 said [bug:low]. After #11374's edit is applied, that revision should be re-judged, so the issue and the PR end up with the same tag.
- RESUBMIT-V3-mirage-shared-memory-ring-close-46 is meant to go out after the reply. It should wait until the corrected reply is posted.
- The item planned_sha256 of reply-47 (aace8cee) predates the permalink repoint. The current bytes are 6a8c9677.

## Steps and models (from the transcripts on aws2, every assistant message)

| Item | Step | Model |
|---|---|---|
| #11381 | finding | Gemini 4 Carbon (attribution.json) |
| #11381 | verification (bare-metal run, t49.log) | Claude Opus 5.5 |
| #11381 | fact sheet, plan, restorations, item | Claude Opus 5.5 (RESUBMIT-V3-ISSUES-qi-10: out.jsonl 14, attempt-1 202, attempt-2 22, attempt-3 70 messages, all claude-opus-5-5) |
| #11381 | text | Claude Opus 5.5 via prose_writer.py (model=claude-opus-5-5), GPT 6.3 Astra round-2 cuts; both Gemini 4 Neon round-3 cuts reverted |
| #11381 | council | GPT 6.3 Astra (round 1 plan, round 2 cut and reader), Gemini 4 Neon through ai-gateway (round 3 cut and reader) |
| #11374 | finding | unknown (attribution.json) |
| #11374 | verification | Claude Opus 5.5 (12 Dec run), Claude Fable 5.2 (14 Dec policy test with deny rules) |
| #11374 | kind | GPT 6.3 Astra (council RESUBMIT-V3-core-admin-6-PR-1017 rounds 1 and 3), Claude Opus 5.5 (priority judge and this judge) |
| #11374 | text, restorations, item | Claude Opus 5.5 (RESUBMIT-V3-ISSUES-qi-9: out.jsonl 54, attempt-1 168, attempt-2 40, attempt-3 28 messages, all claude-opus-5-5; writer-sec.log model=claude-opus-5-5); GPT 6.3 Astra cuts |
| #11374 | council | GPT 6.3 Astra (-sec round 1 cut and reader; plan and prose rounds of the first item) |
| #47 reply | verification (unit, wrap, firewall build, live bare-metal runs) | Claude Opus 5.5 (RESUBMIT-V3-mirage-shared-memory-ring: out.jsonl 172, attempt-1 212, attempt-2 42, attempt-3 132 messages, all claude-opus-5-5) |
| #47 reply | text | Claude Opus 5.5 via prose_writer.py, GPT 6.3 Astra cuts; post-cut edits by Claude Opus 5.5 |
| #47 reply | council | GPT 6.3 Astra (reply round 1 cut and reader) |
| all three | judging (this lane) | Claude Opus 5.5 |

No mail items were assigned, so none were left to the mail judge.
