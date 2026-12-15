# POSTJUDGE-20261215-1457-1: verdicts for three body edits of our qubes-issues reports

Judge model: anthropic/claude-opus-5-5 (this session's transcript, every assistant message). skills loaded: qubes-description-quality, qubes-submission-council, qubes-code-quality (C8 n/a, no code), clear-human-communication, qubes-maintainer-review, JUDGE-QUEUE README 2026-12-15T15:02Z. Final live read of the three issues and their timelines: 2026-12-15T15:2xZ (anonymous API, 9 calls).

All three are held for one reason in the queue items, not in the texts. Each item's `title` field is `"unchanged: <live title>"`. `post_apply.py` (lines 130-135 and 467-468) treats an issue-edit item's title as the new title. A verdict that carries the live title is refused as a mismatch, and a verdict that copies the item would rename the live issue to "unchanged: ...". The bodies passed every other check, so they need no new council round. Lane RESUBMIT-ISSUES-qi-8 should drop the `title` key (or set it to the exact live title). For 11412, it should instead set a prefix-free title that has had one council round. A re-judge then needs only the item check and a fresh live read.

| Item | Decision | Reason | style-check (exact bytes) |
|---|---|---|---|
| RESUBMIT-ISSUES-qi-8-qubes-issues-11408 | hold | item title field "unchanged: ..." would be refused or applied as the new title | 0 FAIL, 1 WARN |
| RESUBMIT-ISSUES-qi-8-qubes-issues-11412 | hold | same title field problem; the live title also keeps the `qubesctl:` component prefix | 0 FAIL, 2 WARN |
| RESUBMIT-ISSUES-qi-8-qubes-issues-11413 | hold | same title field problem | 0 FAIL, 1 WARN |

Verdicts: `JUDGE-QUEUE/verdicts/<id>.json`, with every check and its note. Style-check output: `style-check-<N>.txt` in this folder.

## Warnings

- S6 long sentence on the `Models used:` line (all three). The rules prescribe that line's one-line form, so it stays.
- 11412 title: "issue titles carry no component prefix". This fails check 11. The title rule dates from 14 Dec and our open items are to be re-checked against it, so the hold asks for a prefix-free title, for example "A qube named disp-mgmt-<target> restored from an untrusted backup gets root in <target> through qubesctl [sec:mid]".
- The INFO lines (S2 and S3 passives on topic subjects) were re-read and are fine.

## What passed, in short

- Duplicates: these are in-place edits of our own open issues. The older TIGHTEN-POSTS drafts for 11412 and 11413 are held as superseded. No other PR or issue covers them, and the only cross-references are our open fix PRs (anaconda-addon#30, mgmt-salt#50).
- Live state at the final read: all three are open and have no comments. The bodies and titles hash to the snapshot values. The only activity by others is andrewdavidwong's triage labels. `P: default` and `P: minor` came from our own templates.
- Council: each planned body is byte-identical to its last clean round (11408 round 4, 11412 round 4, 11413 round 7). PLAN.md and every round's SUMMARY.md and RESPONSES.md are present.
- Claims: every quoted line, version and line range appears at the tracker permalinks (608db4e1, cb6b764d and 670b1371, all on origin/main) or in the upstream sources they link. No placeholder is left.
- Grounds: all four slots are in each Brief summary. Priority: I agree with sec:mid, sec:mid and sec:low. For 11413, only DoS was shown, but QSB-078 covers this exact exposure of the dom0 LVM parser, so the kind stays sec and the priority stays low.
- The SEC-KIND-XFAM final records have no entry for any of these three issues. The lane's statement that it "confirmed no change" means only that nothing there asks for a change.

## Model record (from the transcripts)

| Step | 11408 | 11412 | 11413 |
|---|---|---|---|
| finding | unknown (attribution) | Gemini 4 Carbon | unknown |
| verification | Claude Opus 5.5 (live); cross-family checks of the logs by GPT 6.3 Astra and Gemini 4 Neon in the council | Claude Opus 5.5, Gemini 4 Neon | Claude Fable 5.2, Gemini 4 Neon |
| text, writer lane (aws2 /srv/lanes/RESUBMIT-ISSUES-qi-8 attempt-1..8 and out.jsonl) | Fable 5.2 drafts; GPT 6.3 Astra 14 Dec 21:19 and 21:48Z; Opus 5.5 last edits 22:11-22:16Z | Fable 5.2 and Opus 5.5 drafts; GPT 6.3 Astra final revisions 21:14 and 21:27Z, after Fable (20:48Z) and Opus (20:58Z) declined | Fable 5.2 drafts; Opus 5.5 and GPT 6.3 Astra 14 Dec; Opus 5.5 last edit 15 Dec 13:04Z |
| council critics (valid) | Astra, Neon, Opus, Fable | Astra, Neon, Carbon, Opus, Fable | Astra, Neon, Carbon, Opus, Fable (part of round 3) |
| this judgement | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |

No Gemini model sent any message in the writer lane. GPT 6.3 Astra wrote parts of the texts as the non-Gemini refusal fallback, and every Models line discloses it. The lanes4 host doesn't resolve from here, so I couldn't check it. All of the writer lane's transcripts were on aws2.

No post, push, comment, mail or Matrix message was made. Nothing was created or removed under claimed/, held/ or done/.
