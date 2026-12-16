# POSTJUDGE-20261216-2035-1: summary, 16 Dec 2026

skills loaded: qubes-description-quality and qubes-submission-council 2026-12-16T20:42Z; CLARITY-RULES.md 20:50Z; qubes-maintainer-review and clear-human-communication searched for their trace and fold rules only, 20:52Z.

One item, one verdict: `JUDGE-QUEUE/verdicts/EXP-U33-F01-issue.json` (written 20:54Z with a temp file and rename). No mail items were assigned to this lane.

| Item | Decision | Reason | Style check | Steps and models (from the transcripts) |
| --- | --- | --- | --- | --- |
| EXP-U33-F01-issue: new issue on QubesOS/qubes-issues, "Windows qube can leak memory to its block device provider [sec:mid]", Bug report template | hold | The trace fold quotes the whole write-phase run log instead of the decisive lines. It is 146 lines and 13,038 of the body's 18,132 bytes, including 8 base64 PowerShell `-EncodedCommand` lines, 16 Windows banner lines, harness names and 12 repeated `secret_at` lines. Since 15 Dec an issue with a live claim folds only the decisive verbatim lines, with the full log on the proof page. Every other check passed. | `style-check --kind issue --repo QubesOS/qubes-issues --title "<title>"` on the exact bytes: 0 failures, 0 warnings, 746 visible words (information only). Output in `style-check-issue.txt`. | Finding: Gemini 4 Neon and Gemini 4 Carbon. Verification: Claude Opus 5.5 and Gemini 4 Neon (EXP-U33-ver); cross-family review by Claude Opus 5.5 (EXP-U33-XFAM). Reference change, builds and test runs: Claude Fable 5.2; test setup and test programs: Claude Opus 5.5. Text: Claude Fable 5.2 drafts, Claude Opus 5.5 revisions, GPT 6.3 Astra cut edits (council round 6). Critics: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. This verdict: Claude Opus 5.5. |

## What would unblock it

The writer lane EXP-U33-F01-FABLE (a Claude writer) cuts the fold to the few verbatim lines of log 02 that prove the claim. It marks each omission inside the code block, so the excerpt stays verbatim. In round 1 the critics objected to omissions without markers, not to a short fold. By content, these are the lines that carry the claim:

- the version block (kernel release, `xen_version 4.19.6`, the dom0 and Xen hypervisor package lines, `KSM_RUN=0`) and the Driver Verifier state (`Verified Drivers: None`);
- the attach state line with `sector-size=512`;
- the three lines of the change made from inside the backend qube (`backend-qube=storage user=root`, `XS_WRITE_OK`, `DOM0_VIEW .../sector-size=4096`);
- the `W1PAGE` write result (`ok=True written=4096`) and one `VICTIM_PASS ... corrupted_lines=0` line;
- the `W1PAGE` scan lines, including `page+0x01000` with the other process's marker text.

The note above the fold can then lose most of what it explains (the dom0 package line, the extra writes and read regions), and the base64 commands, banners and `secret_at` list stay on the proof page. The cut text then needs one cut-only council round, or an orchestrator decision that names it, and a new sha256 in the item before it is requeued.

## Checks

Full notes are in the verdict file. In short:

| # | Result | Note |
| --- | --- | --- |
| 1 kind | pass | new-issue |
| 2 duplicates | pass | final searches 20:44Z and 20:52Z find nothing; only qubes-issues#11361 (closed, other bug) is ours; the held xenvbd queue items are superseded mail drafts |
| 3 maintainers | pass | no thread; no reply yet to our win-pv-devel report msg00083 |
| 4 timing | pass | the mail it depends on went out at 20:14:17Z and its archive link is in the body |
| 5 second family | pass | Gemini finding, confirmed by Claude Opus 5.5 (EXP-U33-XFAM, all Claude) and reproduced by the Claude writer lane's runs |
| 6 authorship | pass | Claude-written text; GPT 6.3 Astra's writer-lane spans touched only `work/handoff/SUMMARY.md` and `STATUS`; no Gemini edits |
| 7 council | pass | round 6 granted and clean; body is the round-6 cut text with the two placeholders filled and one Brief summary sentence restored to reviewed wording (allowed by the round) |
| 8 grounds | pass | all four in the Brief summary |
| 8a priority | pass | `sec:mid`, agrees (GPT 6.3 Astra and Gemini 4 Neon kept it in the council; XFAM confirmed it) |
| 9 claims | pass | proof permalink and archive link answer 200 and show every stated fact; source line 1863 read in a local clone |
| 10 style | pass | 0 failures, 0 warnings |
| 11 text rules | fail | fold not decisive-lines-only (see above); disclosure sentence, title tag and proof-page model list pass |
| 12 template | pass | Bug report template, exactly the six headings |
| 13 code | n/a | no PR |

## Model record of the item

Counts are assistant messages, read from the transcripts on aws2.

| Lane | Models |
| --- | --- |
| EXP-U33 (finder) | Gemini 4 Neon 290, Gemini 4 Carbon 111, Claude Fable 5.2 36 (orientation: rules, clones, upstream series), Claude Opus 5.5 71 (all provider errors, no content) |
| EXP-U33-ver | Claude Opus 5.5 90, Gemini 4 Neon 80 |
| EXP-U33-XFAM | Claude Opus 5.5 52 |
| EXP-U33-F01-FABLE (writer, attempts 1 to 11 and current) | Claude Fable 5.2 440, Claude Opus 5.5 602, GPT 6.3 Astra 127 (status checks and handoff notes only), Claude Fable 5.1 62 (all empty errors) |
| Council EXP-U33-F01-issue | rounds 1 to 5: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (some empty answers); round 6 cut pass and reader test: GPT 6.3 Astra |

The proof page's one-line model list (finding by Gemini 4 Carbon and Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, test programs and setup by Claude Opus 5.5, reference change and test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5) matches these counts. Fable 5.2's orientation in EXP-U33 produced no finding content, so I didn't count its absence as a gap.

## Notes for the orchestrator

- The item's `sha256` field (`a46c5b4d...`) and its `proof_placeholders_replaced` hash (`e9b11ab3...`) don't match the current body (`0867af89...`). The archive-link replacement at 20:28:12Z didn't update the item. `post_apply.py` checks the verdict's hash, so this doesn't block posting, but the requeued item should carry the new hash. Putting the placeholder back into the current body gives exactly `e9b11ab3...`, so that replacement changed nothing else.
- The writer lane's STATUS of 16 Dec 16:54 still cited the user's pause of 15 Dec (~23:5x UTC) on new issues and report mails. I found no record of it being lifted in the rules, the tracker's ops pages or the queue README. But the orchestrator relaunched the lane, granted round 6 and sent the companion mail today, and other new items were posted today. Please confirm at requeue that the pause no longer applies to new security issues.
- The round-6 reader marked "The extra pages' contents varied by run." and "The report describes a three-part fix." as skimmable, and the record doesn't say why they stayed. The reader also couldn't tell whether "Its first part is a weaker version ..." describes the tested build. The writer can settle these in the same pass: delete, or write down why they stay.
- xenbits answers automated fetches of the source permalink with a bot check, so judges can't open it directly. Line 1863 of `src/xenvbd/frontend.c` at `df4cd2c55715` (local clone in `/srv/lanes/EXP-U33-ver/src/xenvbd` on aws2) opens the locked block in the backend watch thread, and line 1866 there calls `FrontendReadDiskInfo`. That matches the sentence that links it.

## This lane's own model record

The first attempt on Claude Opus 5.5 was declined (1 error message). Claude Fable 5.1 then read the brief, the queue item and the first wave of records (3 messages) before two provider errors (direct and gateway). Claude Opus 5.5 did every check, the verdict and this summary. Nothing was posted, pushed or mailed, and no subagent was started. council.py wasn't run. Nothing was created under `claimed/`, `held/` or `done/`.
