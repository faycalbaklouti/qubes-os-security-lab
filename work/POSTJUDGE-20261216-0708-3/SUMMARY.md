# POSTJUDGE-20261216-0708-3

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5` on every assistant message of this session's out.jsonl). I wrote none of these texts. All six items are issue edits of our own open issues, and all six get `post`.

skills loaded: qubes-description-quality, qubes-submission-council (read in full), with qubes-code-quality, qubes-maintainer-review and clear-human-communication as listed in context, 2026-12-16T07:15Z. No compaction happened.

## Verdicts

| Item | Target | Decision | Reason | style-check `--kind issue` |
|---|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83 | mirage/mirage-qubes#83 | post | Round 3 is clean. The new lead says what breaks for a unikernel author, and the proof page at 135db2a has the per-step model list. This answers the 04:54Z hold. | 0 FAIL, 1 WARN |
| RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85 | mirage/mirage-qubes#85 | post | Round 2 is clean. The body is the cut text with whitespace fixes and the new permalink. The proof page now has the #85 model list. | 0 FAIL, 5 WARN |
| RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545 | mirage/mirage-tcpip#545 | post | The orchestrator granted round 4 (GRANT-ROUND-4), and it is clean. The body is the round-4 cut with only the permalink moved. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388 | QubesOS/qubes-issues#11388 | post | Round 3 is clean. The body is the round-3 cut minus the sentence the reader flagged, which RESPONSES.md records, plus the new permalink. The title is the round-2 cut title. | 0 FAIL, 2 WARN |
| RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395 | QubesOS/qubes-issues#11395 | post | Round 3 is clean, and the title_file is correct now. The earlier verdict was withdrawn because it named a wrong title path. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11397 | QubesOS/qubes-issues#11397 | post | Round 2 is clean. The proof page at 135db2a has the #11397 model list, which answers the 04:56Z hold. | 0 FAIL, 2 WARN |

The style-check outputs are in `style/<id>.txt`. No item is a `mail`.

## WARN answers

- #83 W11 (item 4): `Msg_chan.recv` and `String.sub` are the function and the exception a maintainer greps for, so both stay.
- #85 S6 long sentence and S6 semicolon (question 1): this is one design question with its reason, and it reads fine as is. W11 twice (questions 1 and 2): these are option and function names the maintainer has to find in the code. W12 "#84's": a possessive on a cross-reference, which is harmless.
- #11388 W12 twice ("the app's window", "the app's text"): ordinary possessives on a noun that isn't code. The lane answered them too.
- #11397 lead names code: it names the command the user types, which D3.3 allows. W11 (Additional information): the command and the permalink are the cause pointer that D3.7 asks for.

## How the checks were done

- Bytes: on the lab host, every planned body and title file has the sha256 recorded in its verdict. I compared each body with the last council round's `cut-body.md`. The only differences are the proof-permalink commit, trailing or double spaces, and, for #11388, the one sentence that RESPONSES.md says was deleted. Every title file is byte-identical to the last round's `cut-title.txt`.
- Proofs: tracker commits 135db2a and d0b6293 are on origin/main. Each proof page has a "Models used for each step of <target>" section, and its content matches the item's `models` record and the transcripts. I found every line quoted in each fold in the published logs with `git grep` at that commit.
- Upstream code: I read the cited lines at their pinned commits. They are mirage-tcpip ipv6.ml L98-100, mirage-net-xen netif.ml L861-873, qubes-gui-agent-wayland qubes_clipboard.c L64-82, mirage-qubes msg_chan.ml, qubes-manager settings.py L377-391 and firewall.py L396-418, and pdf-converter client.py L753-766. They support what the bodies say.
- Duplicates: each target has exactly one queue item, with no done, held or claimed entry. submissions.md lists only the issue itself and our PR #84. The linked PRs are still open at the final read: mirage-qubes#84 (ours), qubes-gui-agent-wayland#1 (ours, also `[bug:low]`), and pdf-converter#68 (guptapratykshh's; the body names it without claiming we tested it).
- Final live read: the anonymous API quota was 0/60 until 07:58:38Z because other lanes had used it. A quota monitor fired early, and my API calls returned 403, so I read each issue's github.com page instead. Its embedded data has the raw body, title, state, updatedAt and timeline. All six bodies and titles match the 07:20:38Z snapshot. None of the issues has a comment or review. Other people's only activity is triage labels on the qubes-issues items, by andrewdavidwong and marmarek on 12-13 Dec. The `old_title_sha256` and `old_body_sha256` values come from those live bytes. For #11395 they equal the earlier judge's values.
- Kind and priority: none is `sec`. SEC-KIND-SWEEP-20261214 kept each tag, and SEC-KIND-XFAM kept #11388 as a bug. My own read also agrees: functional, DoS-only or intra-qube effects, and triage set `P: minor` on all three qubes-issues items. I found no PRIORITY-* verdict that covers these items.

## Steps and models (from the transcripts)

All writer-lane transcripts are on aws2. lanes4 is unreachable, but no item depends on it. Every assistant message is `anthropic/claude-opus-5-5`: other-6 (490 messages across out.jsonl and attempt-2), other-7 (285), qi-10 (596), qi-11 (385), qi-12 (455).

| Item | Finding | Verification | Text (draft / edits / cuts) | Council critics |
|---|---|---|---|---|
| #83 | unknown (RESUBMIT-ATTRIB) | Claude Opus 5.5, bare metal | Claude Fable 5.1 (writer.log) / Claude Opus 5.5 / GPT 6.3 Astra | round 1 Gemini 4 Neon (plan only), rounds 2-3 GPT 6.3 Astra |
| #85 | unknown | Claude Opus 5.5, bare metal | Claude Fable 5.1 / Claude Opus 5.5 / GPT 6.3 Astra | GPT 6.3 Astra, rounds 1-2 |
| #545 | Gemini 4 Carbon | Gemini 4 Neon and Claude Opus 5.5, harness | Claude Fable 5.1 / Claude Opus 5.5 / GPT 6.3 Astra and Gemini 4 Neon (four DELETE cuts only) | GPT 6.3 Astra, rounds 1-3; Gemini 4 Neon, round 4 |
| #11388 | Gemini 4 Carbon | Claude Opus 5.5, bare metal (fix PR proof) | Claude Opus 5.5 (prose_writer.log) / Claude Opus 5.5 / GPT 6.3 Astra | GPT 6.3 Astra, rounds 1-3 |
| #11395 | unknown | unknown | Claude Opus 5.5 (writer.log) / Claude Opus 5.5 / GPT 6.3 Astra | GPT 6.3 Astra, rounds 1-3 |
| #11397 | unknown | Claude Opus 5.5, bare metal | Claude Fable 5.1 (writer.log) / Claude Opus 5.5 / GPT 6.3 Astra | GPT 6.3 Astra, rounds 1-2 |

No Gemini model wrote or reworded any submitted text. The only Gemini text change is the #545 round-4 cut pass, which deleted four short spans and added no words. This judgement is by Claude Opus 5.5.

Notes for follow-up (these do not block):

- The #83 title names code places rather than symptoms. The round-3 reader raised this, and the lane answered it as non-blocking because a symptom title for four unrelated bugs would not fit. I accept that for a mirage repository, where the D3.3 component-prefix rule doesn't apply.
- The quota monitor's shell check fired before the reset. A later monitor should compare a parsed integer and fail closed.
