# POSTJUDGE-20261216-0932-1: SUMMARY

Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5) for every assistant message of this session; no fallback. Checked at 2026-12-16T09:48:27Z.
skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-maintainer-review and qubes-code-quality rules via AGENTS.md (09:37Z).

Final live read: the anonymous API quota was used up by another lane between my rate check (60/60) and the reads, so the live read used the public github.com pages (state, comment authors and times, comment text) together with GITHUB-SNAPSHOT taken 2026-12-16T09:29:32Z. old_title_sha256 and old_body_sha256 come from the snapshot bodies and match the earlier judges' REST-based values. post_apply.py checks them again live and holds on any mismatch.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10 | post | Lead now says what breaks (the 08:17Z hold is fixed). Body = round-3 clean cut plus the pipeline permalink repoint. bug:low per SEC-KIND-XFAM. Every value is on the linked pages. No comments. | 0 FAIL, 4 WARN: W11 x3 on the release line and the Expected/Actual lines (paths and values the reader must type or find); S6 semicolon in the "Normal use needs no workaround" line (two short clauses, left as is) |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377 | post | Round-3 clean, plus the reader-answer deletions in round-3 RESPONSES.md and the three evidence-only edits the orchestrator accepted at 09:20Z. Every value is on the 16 Dec proof page. No comments. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330 | post | The -holdfix round 2 (clean) is accepted as the last round by the orchestrator at 09:20Z. Two documented whitespace fixes and the pipeline repoint. Every value is on the linked pages. No comments. | 0 FAIL, 1 WARN: the lead names qubes-guid and -p, which are the program and the input that trigger the bug |
| RESUBMIT-V3-mirage-shared-memory-ring-reply-47 | post | Answers palainp's retest request on head f1f4c823, still the head. Every number is on the 47-retest proof page. psafont's 08:55:36Z stdint question is for the PR author. No comment of ours on #47. Note: the item's planned_sha256 (aace8cee) is stale from before the permalink repoint; the verdict approves sha 6a8c9677. | 0 FAIL, 3 WARN: W12 possessives ("#45's", "firewall's ... peer's", "#46's"), short and in the repository's own style, as the lane noted |
| REV-193-MARMAREK-A2-reply | post | The revision is live (e8336df4, tree acc76afa). Each sentence was checked against the live diff and matches marmarek's requested condition. Nobody has answered the thread yet. | 0 FAIL, 0 WARN |

## Steps and models (from the transcripts on aws2 /srv/lanes/<lane>/out.jsonl and attempt-*/out.jsonl, and the council records)

| item | finding | verification | text | council critics |
|---|---|---|---|---|
| whonix-10 | unknown (RESUBMIT-ATTRIB) | Claude Opus 5.5 | Claude Fable 5.1 draft (writer.log), Claude Opus 5.5 opening and edits (lane transcripts: claude-opus-5-5 only) | GPT 6.3 Astra (rounds 1-3) |
| 11377 | unknown | Claude Opus 5.5 (16 Dec bare-metal re-run); earlier Opus 5.5, Fable 5.2, Gemini 4 Carbon | Claude Opus 5.5 (prose_writer and lane, claude-opus-5-5 only) | GPT 6.3 Astra (rounds 1-3) |
| 11330 | Gemini 4 Neon | Gemini 4 Neon; Claude Opus 5.5 (stock 4.3.20 re-run) | Claude Opus 5.5 (writer.out and lane, claude-opus-5-5 only) | GPT 6.3 Astra (rounds 1-4, holdfix plan and title); Gemini 4 Neon (holdfix round-2 body cut: two DELETEs only) |
| mirage reply-47 | n/a (retest asked by palainp) | Claude Opus 5.5 (unit, wrap, live bare metal) | Claude Opus 5.5 (prose_writer and lane) | GPT 6.3 Astra (round 1) |
| A2 reply | Gemini 4 Carbon (original finding and patch) | Claude Opus 5.5 | Claude Opus 5.5 (attempt-3, all claude-opus-5-5); the 29 GPT 6.3 Astra fallback messages in attempt-1 (23:58-23:59Z) only read files and updated todos | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (reply rounds 1-4), GPT 6.3 Astra (v2 round 1) |
| this judging | - | - | - | Claude Opus 5.5 (judge) |

No mail items in this batch. council.py was not run, no claim or held/done file was created, and nothing was posted.
