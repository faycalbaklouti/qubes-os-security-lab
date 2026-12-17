# POSTJUDGE-20261217-0251-2: verdicts for five queue items

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this session). Skills loaded: qubes-description-quality, qubes-submission-council, with clear-human-communication and the AGENTS.md rules in context, 2026-12-17 02:52 UTC. Live GitHub reads: 17 Dec about 02:58 UTC, with a final #6768 read just before the verdicts. Nothing was posted, pushed or mailed. No subagent was started and council.py was not run. No file under claimed/, held/ or done/ was touched.

| Item | Decision | Reason | Style check on the planned bytes |
|---|---|---|---|
| EXP-U43-ver-qubes-mcp-lead-clone-issue | hold | The planned `issue.md` starts with a `Title:` line, so the executor would post the title inside the body | issue: 1 FAIL (security-grounds, caused by the Title line), 1 WARN S6; body-only copy: 0 FAIL, 1 WARN S6 |
| EXP-U43-ver-qubes-mcp-menu-items-issue | hold | same | same pattern: 1 FAIL, 1 WARN; body-only 0 FAIL, 1 WARN |
| EXP-U43-ver-qubes-mcp-policy-oracles-issue | hold | same | same pattern: 1 FAIL, 1 WARN; body-only 0 FAIL, 1 WARN |
| EXP-U52-ver-qubes-salt-config-grpcproxy-bypass | hold | same | same pattern: 1 FAIL, 1 WARN; body-only 0 FAIL, 1 WARN |
| EXP-U50-01-FABLE (comment on QubesOS/qubes-issues#6768) | post | All checks pass | comment --sec: 0 FAIL, 1 WARN S6 |

Full checker output: `style-check-all.txt` in this folder.

## The fix for the four holds

Writer lane COMMUNITY-SEC-DRAFT, or the orchestrator on its behalf, lists a body-only file in `planned` for each item. That file is `issue.body.md` with `TRACKER_SHA` replaced by `0140b6104c178a4fbbcd626ae2595104ed77f7f2`, the same mechanical fill already applied to `issue.md`, and its sha256 goes in the item. No wording changes, so no new council round is needed. The title already sits in the item's `title` field and equals the round's Title line.

Every other check passed for these four items:
- No duplicates in any state.
- qubes-mcp head is still `9bf3b7d`.
- qubes-salt-config moved to `b01a62c`, but the files the report cites are unchanged since `08470ce`.
- The proof pages at `0140b61` are byte-identical to what the last council rounds reviewed.
- Each council's last round is clean with every point answered, and the orchestrator released the items on 17 Dec at 01:12Z.
- Cross-family confirmation came from EXP-U43-XFAM and EXP-U52-XFAM (Claude Opus 5.5) of Gemini-found and Gemini-verified findings.
- Only Claude wrote the texts.

The qubes-air item (EXP-U52-ver-qubes-air-sshproxy-bypass, not in this batch) waits on the qubes-salt-config one, so this hold also delays it.

## WARN sentences

- S6 on the issues' one-line `Models used:` disclosure: the disclosure form keeps it on one line. The older two-line form (`Models used:` then `Written with AI assistance.`) is accepted, because the texts were written on 14 Dec.
- S6 on the #6768 comment's parenthesised disclosure: that is the required comment form, kept on one line.

## Notes for the record

- QubesOS/qubes-desktop-linux-common#84, cited by the menu-items text, is our own PR ([bug:low]) and still open, as the text says. It is a different project and threat model from the qubes-mcp report, so the tags don't have to match.
- In EXP-U50-01-FABLE, GPT 6.3 Astra answered parts of attempts 2, 5 and 9 (62, 3 and 40 messages). Its tool calls touched only lane notes, a test cleanup script and `council/EXP-U50-01-FABLE/round-3/RESPONSES.md`, never `texts/comment.md` or the proof README. A GPT-written council answer is process text, not submitted text.
- The #6768 council: round 1 was incomplete and round 2 has no SUMMARY.md. Neither was counted, and the lane restarted at round 3. Rounds 5 and 6 have orchestrator grants.
- `/srv/lanes/EXP-U50-01-FABLE-R6` doesn't exist on aws2. The R6 work in this item's record is in SG-EXP-U50-01 (62 of 62 messages by Claude Opus 5.5), and the item says that lane changed no text.
- lanes4 doesn't resolve from aws2. No item needed a lanes4 transcript.

## Steps and models, from the transcripts on aws2

| Item | Finding | Verification | Cross-family review | Text | Council critics (last round) |
|---|---|---|---|---|---|
| qubes-mcp lead-clone, menu-items, name-probes | EXP-U43: Gemini 4 Neon 117, Claude Fable 5.2 34 | EXP-U43-ver: Gemini 4 Neon 42 | EXP-U43-XFAM: Claude Opus 5.5 41 | COMMUNITY-SEC-DRAFT: Claude Fable 5.2 and Claude Opus 5.5 only | lead-clone r11: GPT 6.3 Astra, Gemini 4 Neon; menu-items r9: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; name-probes r12: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 |
| qubes-salt-config gRPC | EXP-U52: Gemini 4 Neon 96 | EXP-U52-ver: Gemini 4 Neon 37, Claude Fable 5.2 28 | EXP-U52-XFAM: Claude Opus 5.5 59 | COMMUNITY-SEC-DRAFT: Claude Fable 5.2 and Claude Opus 5.5 only | r14: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| #6768 comment | EXP-U50: Claude Opus 5.5 368 | EXP-U50-ver: Gemini 4 Neon 31, Gemini 4 Carbon 13; KDE run EXP-U65: Claude Opus 5.5 240 | n/a (finder and verifier already differ in family) | EXP-U50-01-FABLE attempt 10 and final session, and SG-EXP-U50-01: Claude Opus 5.5 only | r6: GPT 6.3 Astra (cut pass and reader) |
| These verdicts | | | | | judge: Claude Opus 5.5 |
